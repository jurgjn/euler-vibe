hf download unsloth/DeepSeek-V4-Flash-0731-GGUF \
    --local-dir unsloth/DeepSeek-V4-Flash-0731-GGUF \
    --include "*UD-Q8_K_XL*"

hf download unsloth/DeepSeek-V4-Flash-0731-GGUF \
    --local-dir unsloth/DeepSeek-V4-Flash-0731-GGUF \
    --include "*UD-Q4_K_XL*"

hf download unsloth/DeepSeek-V4-Flash-0731-GGUF \
    --local-dir unsloth/DeepSeek-V4-Flash-0731-GGUF \
    --include "*UD-Q3_K_XL*"

hf download unsloth/DeepSeek-V4-Flash-0731-GGUF \
    --local-dir unsloth/DeepSeek-V4-Flash-0731-GGUF \
    --include "*dspark*"

hf download unsloth/Qwen3.8-27B-GGUF \
    --local-dir unsloth/Qwen3.8-27B-GGUF \
    --include "Qwen3.8-27B-UD-Q6_K_XL.gguf"

# euler-inkling: the original NVFP4 experts with everything else at Q8_0, the
# BF16 vision encoder, and the checkpoint's own DSpark drafter in BF16, in the
# format mainline llama.cpp reads (.gguf_file so tools don't mix it up with
# Unsloth's own format; rename to .gguf)
hf download ggml-org/Inkling-2-Mini-GGUF \
    --local-dir ggml-org/Inkling-2-Mini-GGUF \
    --include "Inkling-2-Mini-NVFP4.gguf" "mmproj-Inkling-2-Mini-BF16.gguf"

hf download unsloth/Inkling-2-Mini-GGUF \
    --local-dir unsloth/Inkling-2-Mini-GGUF \
    --include "dspark/dspark-Inkling-2-Mini-BF16-mainline.gguf_file"
mv unsloth/Inkling-2-Mini-GGUF/dspark/dspark-Inkling-2-Mini-BF16-mainline.gguf_file \
    unsloth/Inkling-2-Mini-GGUF/dspark-Inkling-2-Mini-BF16-mainline.gguf
