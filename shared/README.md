# Shared data sets

Public data sets downloaded to `/cluster/work/beltrao/jjaenes-shared` by the Slurm scripts in this directory. Use these files instead of downloading the same data again. To make the directory visible, read-only, inside an apptainer container, bind it with:
```
apptainer exec --bind /cluster/work/beltrao/jjaenes-shared:/cluster/work/beltrao/jjaenes-shared:ro <image.sif> <command>
```
For `euler-claude`, copy the lines you need from [`mounts`](mounts) into the project's `.euler-vibe/mounts`. One line mounts `foldcomp-dbs/`; the other mounts the PDB squashfs image itself, rather than the directory that holds it, at the image's own path, so its files appear under `/cluster/work/beltrao/jjaenes-shared/rcsb/rcsb_2026_11_25.sqfs/`. That line is a glob, so it also mounts any later `rcsb_*.sqfs` image, each at its own path. Binding the whole directory, as above, only shows the image as a file, which you can still read in Python (see [rcsb](#rcsb)).

| Path | Contents | Size | Status |
| --- | --- | --- | --- |
| [`foldcomp-dbs/`](#foldcomp-dbs) | AlphaFold DB v4 predictions in Foldcomp format: Swiss-Prot, human, yeast, *E. coli* | 3.2 GB | Complete, downloaded 2026-11-30 |
| [`rcsb/rcsb_2026_11_25.sqfs`](#rcsb) | Squashfs image of a PDB subset from PDBe: all current entries as mmCIF, `derived_data/`, `doc/` | 94 GB | Complete, PDB release of 2026-11-25, downloaded 2026-12-01 |

## foldcomp-dbs

Prebuilt [Foldcomp](https://github.com/steineggerlab/foldcomp) databases of [AlphaFold DB](https://alphafold.ebi.ac.uk/) v4 predictions, from `https://opendata.mmseqs.org/foldcomp`. These are the same files that `foldcomp.setup('<db>')` fetches. Downloaded by [`download_foldcomp_dbs.sbatch`](foldcomp-dbs/download_foldcomp_dbs.sbatch).

| Database | Contents | Structures | Size |
| --- | --- | --- | --- |
| `afdb_swissprot_v4` | All Swiss-Prot entries | 542,378 | 2.9 GB |
| `h_sapiens` | Human proteome. Proteins longer than 2,700 residues are split into overlapping fragments (`-F1-`, `-F2-`, ...), which is why there are 2,887 entries beyond `-F1-` | 23,391 | 224 MB |
| `s_cerevisiae` | Yeast proteome | 6,039 | 45 MB |
| `e_coli` | *E. coli* proteome | 4,363 | 21 MB |

Each database `<db>` consists of four files in MMseqs2 database layout:
- `<db>`: the compressed structures, concatenated.
- `<db>.index`: the offset and length of each entry.
- `<db>.lookup`: the name of each entry, e.g. `AF-P00519-F1-model_v4.pdb`.
- `<db>.dbtype`: the database type.

Read structures in Python (`pip install foldcomp`):
```python
import foldcomp

db_path = "/cluster/work/beltrao/jjaenes-shared/foldcomp-dbs/h_sapiens"
with foldcomp.open(db_path, ids=["AF-P00519-F1-model_v4.pdb"]) as db:
    for title, pdb in db:  # pdb: PDB-format text, pLDDT in the B-factor column
        ...
```
- `ids` must match the names in `<db>.lookup` exactly, including the `.pdb` suffix. Missing IDs are skipped with a message rather than an error. Leave out `ids` to iterate over the whole database, or index it with `db[i]`.
- The first value is the structure's `TITLE` (e.g. `ALPHAFOLD MONOMER V2.0 PREDICTION FOR TYROSINE-PROTEIN KINASE ABL1 (P00519)`), not its file name.
- The compression is lossy. Foldcomp stores torsion angles and rebuilds the coordinates from them, so the rebuilt structures differ from the AlphaFold DB files by about 0.08 Å RMSD for backbone atoms and 0.14 Å for all atoms ([Kim et al.](https://doi.org/10.1093/bioinformatics/btad153)). For the original coordinates, or the newer v6 predictions, use the AlphaFold DB v6 mirror in `/cluster/work/beltrao/shared/alphafold/v6/`.

To add another database, such as `afdb_rep_v4` or `afdb_uniprot_v4`, add it to `DBS` in the script and resubmit it. Files that are already complete are skipped.

## rcsb

`rcsb/rcsb_2026_11_25.sqfs` is a read-only squashfs image of subsets of the wwPDB archive, mirrored from PDBe (`rsync.ebi.ac.uk::pub/databases/pdb`) on 2026-12-01. It holds the PDB release of 2026-11-25, the weekly update prepared on 2026-11-20. One image file avoids the quarter of a million small files that would otherwise sit on `/cluster/work`. The image contains:

| Path | Contents | Files | Size |
| --- | --- | --- | --- |
| `data/structures/divided/mmCIF/` | Latest version of every current entry, as `xx/1abc.cif.gz`, where `xx` is the middle two characters of the ID, e.g. `hh/4hhb.cif.gz`. Crystal structures are stored as the asymmetric unit, not as biological assemblies | 263,479 | 93.7 GB |
| `derived_data/` | `pdb_seqres.txt` (sequences of all chains), `pdb_entry_type.txt`, `index/*.idx` (authors, compounds, resolution, ...) | 15 | 0.67 GB |
| `doc/` | Format descriptions (PDB format, `mmcif_pdbx.dic`), newsletters, revision logs | 466 | 0.41 GB |
| `data/status/latest` | Only the symlink to the weekly update, `latest -> 20261120` | 1 | |

The `.cif.gz` files are stored as they are, so the image (94.2 GB) is barely smaller than the files in it (94.8 GB).

Mount the image with `squashfuse /cluster/work/beltrao/jjaenes-shared/rcsb/rcsb_2026_11_25.sqfs <dir>`, or bind it into an apptainer container. For example, this mounts the image's contents at `/pdb`, so that entry 4HHB is at `/pdb/data/structures/divided/mmCIF/hh/4hhb.cif.gz`:
```
apptainer exec --bind /cluster/work/beltrao/jjaenes-shared/rcsb/rcsb_2026_11_25.sqfs:/pdb:image-src=/ <image.sif> <command>
```

If you can't mount the image, read files straight from the image in Python with [PySquashfsImage](https://github.com/matteomattei/PySquashfsImage) (`pip install PySquashfsImage zstandard`). This works, for example, inside an `euler-claude` container that binds the whole directory, where the image is only a file and `squashfuse` fails because FUSE isn't available. `zstandard` is needed because the image's metadata is compressed with zstd:
```python
import gzip
from PySquashfsImage import SquashFsImage

image_path = "/cluster/work/beltrao/jjaenes-shared/rcsb/rcsb_2026_11_25.sqfs"
with SquashFsImage.from_file(image_path) as image:
    cif = gzip.decompress(image.select("/data/structures/divided/mmCIF/hh/4hhb.cif.gz").read_bytes()).decode()
    names = [f.name for f in image.select("/data/structures/divided/mmCIF/hh")]  # list a directory
```
Paths inside the image start with `/`. Opening the image takes about 2 seconds. In a test, whole directories of entries were read at 150–400 files (45–120 MB) per second. For large files such as `derived_data/pdb_seqres.txt`, `iter_bytes()` reads a file in chunks instead of all at once.

The image is built in three steps, run from [`build.ipynb`](rcsb/build.ipynb):
1. [`rsyncPDB.sbatch`](rcsb/rsyncPDB.sbatch) mirrors the subsets to `/cluster/scratch/$USER/rsyncPDB`. The script is adapted from RCSB's [`rsyncPDB.sh`](https://files.wwpdb.org/pub/pdb/software/rsyncPDB.sh) and runs with `--delete`, so a rerun updates an existing mirror.
2. [`squashPDB.sbatch`](rcsb/squashPDB.sbatch) packs the mirror into `/cluster/scratch/$USER/rcsb_<release date>.sqfs`, named after the archive release it holds.
3. The image is copied to `/cluster/work/beltrao/jjaenes-shared/rcsb/` with `rclone`, checked against the scratch copy with `md5sum`, and unpacked once in full with `unsquashfs` to check that every file can be read.
