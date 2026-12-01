#!/usr/bin/env bash
#SBATCH --job-name=download_foldcomp_dbs
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem-per-cpu=1G
#SBATCH --time=01:00:00
#SBATCH --output=download_foldcomp_dbs.log.txt
#
# Download prebuilt Foldcomp databases of AlphaFold DB v4 predictions: the same files that
# foldcomp.setup('<db>') fetches, see:
#   https://github.com/steineggerlab/foldcomp#downloading-databases
#
# Submit via:
#   sbatch download_foldcomp_dbs.sbatch
#
# Files already downloaded are skipped, so an interrupted job can simply be resubmitted.
# Read a database with foldcomp.open('<DEST>/<db>') in Python, or `foldcomp decompress`.

set -euo pipefail

DEST=/cluster/work/beltrao/jjaenes-shared/foldcomp-dbs
URL=https://opendata.mmseqs.org/foldcomp              # server used by foldcomp.setup(); redirects to S3
export https_proxy=http://proxy.service.consul:3128   # compute nodes reach the internet only via the ETH proxy

DBS=(
  afdb_swissprot_v4   # Swiss-Prot, 3.1 GB
  h_sapiens           # human proteome, 234 MB
  s_cerevisiae        # yeast proteome, 47 MB
  e_coli              # E. coli proteome, 22 MB
)

# Download $URL/$1 to $DEST/$1, resuming a partial download from an earlier run. The final
# name only appears once the file is complete, so files that exist are skipped.
fetch() {
  if [[ -e $DEST/$1 ]]; then
    echo "$(date '+%F %T') skipping $1, already downloaded"
    return
  fi
  echo "$(date '+%F %T') downloading $URL/$1"
  curl -fsSL --retry 10 --retry-all-errors -C - -o "$DEST/$1.part" "$URL/$1"
  mv -- "$DEST/$1.part" "$DEST/$1"
}

mkdir -p "$DEST"
for db in "${DBS[@]}"; do
  for ext in "" .index .dbtype .lookup; do
    fetch "$db$ext"
  done
  # Only some databases (afdb_uniprot_v4, afdb_rep*) have a .source file
  if curl -sfIL -o /dev/null "$URL/$db.source"; then
    fetch "$db.source"
  fi
done

for db in "${DBS[@]}"; do
  echo "$(date '+%F %T') done: $DEST/$db ($(wc -l < "$DEST/$db.index") structures, $(du -h --apparent-size -- "$DEST/$db" | cut -f1))"
done
