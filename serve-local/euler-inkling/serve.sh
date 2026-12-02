#!/usr/bin/env bash
set -v -x -e -u -o pipefail

# Expected from the euler-inkling wrapper
: "${EUVIBE_DIR:?must be set}"
: "${EUVIBE_PORT:?must be set}"
: "${EUVIBE_MODEL:?must be set}"
: "${EUVIBE_MODEL_FILE:?must be set}"
: "${EUVIBE_MMPROJ_FILE:?must be set}"
: "${EUVIBE_DRAFT?must be set, empty for no drafter}"
: "${EUVIBE_SERVED_MODEL_NAME:?must be set}"
: "${EUVIBE_CONTEXT_LENGTH:?must be set}"

echo EUVIBE_DIR is $EUVIBE_DIR, EUVIBE_PORT is $EUVIBE_PORT

# https://github.com/ggml-org/llama.cpp/pkgs/container/llama.cpp
# Inkling 2 Mini needs b12611 or later: older builds lose the per-expert NVFP4
# scales on the second and third pass through the looped layers. The CUDA 12.8
# image, as server-cuda13 has CUDA 13.5, newer than the rtx_4090 nodes' driver
# (580, CUDA 13.0)
export EUVIBE_IMAGE=docker://ghcr.io/ggml-org/llama.cpp:server-cuda-b12921
export EUVIBE_SIF=$EUVIBE_DIR/serve-local/sandboxes/llama.cpp_server-cuda-b12921.sif
if [[ ! -f $EUVIBE_SIF ]]; then
    set +x
    echo "Missing $EUVIBE_SIF, pull it with:" >&2
    echo "    singularity pull $EUVIBE_SIF $EUVIBE_IMAGE" >&2
    exit 1
fi

export FROM="$(hostname):"

export OVERLAY_DIR="$TMPDIR/euler-vibe.$$"
echo ${FROM} OVERLAY_DIR is $OVERLAY_DIR
mkdir -p "$OVERLAY_DIR"/{home,models,overlay,tmp}

# Use exactly 2 GPUs, even if the job or node has more: the first two of
# those visible here (CUDA_VISIBLE_DEVICES under Slurm, else all on the node);
# --tensor-split below is tuned for 2x rtx_4090
IFS=, read -r -a GPUS <<< "${CUDA_VISIBLE_DEVICES:-$(nvidia-smi --query-gpu=index --format=csv,noheader | paste -sd,)}"
if (( ${#GPUS[@]} < 2 )); then
    echo "${FROM} Need 2 GPUs, found ${#GPUS[@]}: ${GPUS[*]}" >&2
    exit 1
fi
export EUVIBE_GPUS="${GPUS[0]},${GPUS[1]}"
echo ${FROM} EUVIBE_GPUS is $EUVIBE_GPUS

# DSpark speculative decoding with the checkpoint's own drafter. Every token
# is still sampled from Inkling itself, so the output distribution is
# unchanged; on 2x rtx_4090 this took decoding from 36 to 49-61 tokens/s
DRAFT_ARGS=()
if [[ -n "$EUVIBE_DRAFT" ]]; then
    DRAFT_ARGS=(
        --model-draft /models/$EUVIBE_DRAFT
        --spec-type draft-dspark
        # Unsloth measured 5 as the fastest; the drafter always decodes its
        # full block of 8, so shorter drafts save no time
        --spec-draft-n-max 5
        # It borrows Inkling's embeddings and output head, so it has to span
        # the same GPUs
        --spec-draft-ngl all
    )
fi

ARGS=(
    --nv
    --cleanenv
    --containall

    # Specifically add an extra bind mount for /tmp as Apptainer default is too small
    --home $OVERLAY_DIR/home:/home
    --bind $OVERLAY_DIR/models:/models:ro --cwd /models
    --bind $OVERLAY_DIR/tmp:/tmp
    --overlay $OVERLAY_DIR/overlay

    --env CUDA_VISIBLE_DEVICES=$EUVIBE_GPUS
    # --nv/--cleanenv clobber the image's LD_LIBRARY_PATH, so llama-server
    # can't find its libraries next to it in /app. Restore it, and keep
    # /.singularity.d/libs so the injected NVIDIA driver libs still resolve
    --env LD_LIBRARY_PATH=/app:/usr/local/lib:/.singularity.d/libs
    --env DO_NOT_TRACK=1

    $EUVIBE_SIF

    --model /models/$EUVIBE_MODEL/$EUVIBE_MODEL_FILE
    --alias $EUVIBE_SERVED_MODEL_NAME
    # Image input; pi is told as much in models.json
    --mmproj /models/$EUVIBE_MODEL/$EUVIBE_MMPROJ_FILE
    "${DRAFT_ARGS[@]}"

    # One session at a time, with the whole context to itself
    --parallel 1
    --ctx-size $EUVIBE_CONTEXT_LENGTH
    # 8 of the 48 layer passes (24 layers, the middle 12 run 3 times) use
    # global attention, the rest a 1024-token window, so the f16 KV cache is
    # only 32 KiB/token: 8 GiB at 262144. 524288 also fits, but with the
    # drafter leaves less than 1 GiB free on the first GPU

    # All on the GPUs, and fail rather than quietly shrink the context. The
    # "cudaMalloc failed: out of memory" at startup is expected: llama.cpp
    # first tries pipeline parallelism, which needs 4 copies of the compute
    # buffers, then retries without it
    --n-gpu-layers all
    --fit off
    --flash-attn on
    # Layers are assigned to GPUs by pass, so with an even split all 24
    # layers' weights land on the first GPU (passes 0-23) and the second only
    # holds KV cache. Splitting at pass 16 puts layers 16-23 and 6 of the 8
    # global KV caches on the second GPU: at 262144 with the drafter, 17.2
    # and 15.0 GiB used
    --tensor-split 1,2

    # https://huggingface.co/unsloth/Inkling-2-Mini-GGUF (Mainline_Support/README.md)
    # Recommended sampling is temperature 1.0 with no truncation, as used by
    # Thinking Machines for evaluation; pi sends the same (models.json)
    --temp 1.0
    --top-p 1.0
    --top-k 0
    --min-p 0.0

    # Only reachable from this node (pi connects via localhost); key matches models.json
    --host 127.0.0.1
    --port $EUVIBE_PORT
    --api-key $OPENAI_API_KEY
)
echo ${FROM} ARGS is "${ARGS[@]}"

FILES=($EUVIBE_MODEL/$EUVIBE_MODEL_FILE $EUVIBE_MODEL/$EUVIBE_MMPROJ_FILE ${EUVIBE_DRAFT:+$EUVIBE_DRAFT})
for f in "${FILES[@]}"; do
    if [[ ! -f $EUVIBE_DIR/serve-local/models/$f ]]; then
        set +x
        echo "Missing $EUVIBE_DIR/serve-local/models/$f, see serve-local/models/README.md for the download" >&2
        exit 1
    fi
done

echo ${FROM} Copying model files ${FILES[*]} to $OVERLAY_DIR/models
printf '%s\n' "${FILES[@]}" > $OVERLAY_DIR/files.txt
rclone copy $EUVIBE_DIR/serve-local/models $OVERLAY_DIR/models \
    --files-from $OVERLAY_DIR/files.txt \
    --progress --stats 1m \
    --transfers=4 \
    --multi-thread-streams=8 \
    --multi-thread-cutoff=64M

echo ${FROM} Starting container
exec singularity run "${ARGS[@]}"
