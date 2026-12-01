#!/usr/bin/env bash
#SBATCH --job-name=squashPDB
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=4G
#SBATCH --time=3-00:00:00
#SBATCH --output=squashPDB.log.txt
#
# Pack the PDB mirror from rsyncPDB.sbatch into a read-only squashfs image.
#
# Submit via:
#   sbatch squashPDB.sbatch
# or, to start once the download job has finished successfully:
#   sbatch --dependency=afterok:<rsyncPDB job ID> squashPDB.sbatch
#
# Mount the image with:
#   squashfuse /cluster/scratch/$USER/rcsb_<release date>.sqfs <dir>
# or bind it into a container:
#   apptainer exec --bind /cluster/scratch/$USER/rcsb_<release date>.sqfs:/pdb:image-src=/ ...

set -euo pipefail

SRC=/cluster/scratch/$USER/rsyncPDB   # MIRRORDIR in rsyncPDB.sbatch

# Name the image after the archive release it holds. data/status/latest points to the
# weekly update (e.g. 20261120, the Friday it was prepared); mmCIF files added or revised
# in it have the release date (the following Wednesday) as their latest revision date.
week=$(readlink "$SRC/data/status/latest") || { echo "$SRC/data/status/latest is missing" >&2; exit 1; }
release=$(find "$SRC/data/structures/divided/mmCIF" -type f -newermt "$week" | head -100 | xargs -r zcat \
  | awk '/^_pdbx_audit_revision_history\./ {f=1; print; next} f && /^#/ {f=0} f' \
  | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | sort | tail -1 | tr - _ || true)  # e.g. 2026_11_25; || true: find stops early after head's 100
DST=/cluster/scratch/$USER/rcsb_${release:?no mmCIF files from the $week update found}.sqfs

opts=(
  -noappend                            # overwrite a leftover .tmp from a killed run
  -comp zstd                           # compresses metadata and the files that aren't .gz
  -action 'uncompressed @ name(*.gz)'  # .gz files are already compressed: store as-is
  -processors "$SLURM_CPUS_PER_TASK"
  -mem 8G                              # default is 25% of the node's RAM, beyond the job's allocation
  -all-root -no-xattrs                 # no user/group IDs or extended attributes
  -action 'chmod(a=rX) @ true'         # read-only: files 0444 (0555 if executable), directories 0555
  -root-mode 0555                      # top directory too (default would be 0777)
  -no-progress
)

echo "$(date '+%F %T') packing $SRC into $DST"
mksquashfs "$SRC" "$DST.tmp" "${opts[@]}"
mv -- "$DST.tmp" "$DST"                # the final name only appears once the image is complete
echo "$(date '+%F %T') done: $DST ($(du -h --apparent-size -- "$DST" | cut -f1))"
