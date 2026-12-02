# euler-vibe
Attempts at sandboxing coding agents on euler with singularity/apptainer, mostly focused on Claude Code (`euler-claude` script). The aim is to let an agent run long, uninterrupted analyses on large data sets, while keeping everything it does on the node it runs on. It has no access to Slurm, so it can't submit or manage jobs. No guarantees, use at your own risk!

- **By default, the agent only sees these mount points:**
  - **Current directory** (the one you start `euler-claude` from), read-write at the same path; writes go straight to the host.
  - **Claude global config** `home/euler-claude` in this repo is mounted in the sandbox as Claude's global config (`~/.claude` and `~/.claude.json`), shared by all projects.
  - **Overlay:** all other writes, including the home directory, installs and caches, go to a persistent image in the project, `.euler-vibe/overlays/euler-claude.img`. It is a single file, so the many small files of installs and caches don't count against the project's file/folder limit, as the euler docs [recommend for Conda](https://docs.hpc.ethz.ch/software/package-managers/conda/#containers).
  - **`/tmp`:** a fresh directory on the node's [local scratch](https://docs.hpc.ethz.ch/hardware/storage/#tmp), deleted when the container exits, instead of apptainer's tiny default.
  - **This repo**, read-only at `$EUVIBE_DIR` with `home/` hidden, so the agent can read the sandbox's own scripts when debugging it.

  Additional mount points, e.g. read-only shared data, can be listed in `.euler-vibe/mounts` (see [`example/.euler-vibe/mounts`](example/.euler-vibe/mounts)).
- **Large data sets are downloaded once.** [`shared/README.md`](shared/README.md) describes shared, read-only copies of public data sets, e.g. the PDB packed into a single squashfs image, that projects can mount instead of downloading them again.
- **Claude doesn't stop to ask for permission.** It runs with `--dangerously-skip-permissions` for long un-interrupted analysis runs.
- **You log in once.** Claude's login and settings (`~/.claude` and `~/.claude.json`) are mounted from `home/euler-claude` in this repo. Every project and session shares them, so you don't have to log in again for each session or project.
- **Claude knows where it runs.** The default global [`CLAUDE.md`](home/euler-claude/.claude/CLAUDE.md), loaded in every project, describes the cluster and the sandbox: which paths are visible, where files go, the software in the image, and the [euler docs](https://docs.hpc.ethz.ch/) to consult.
- **The sandbox image stays in sync with its definition.** By default, the sandbox image is `sandboxes/euler-claude.sif` in this repo, built from [`sandboxes/euler-claude.def`](sandboxes/euler-claude.def). A project can bring its own sandbox image instead, as `.euler-vibe/euler-claude.def` (and `.sif`) in the project, e.g. [`example/.euler-vibe/euler-claude.def`](example/.euler-vibe/euler-claude.def). If the sandbox image's `.def` has been edited, the next `euler-claude` start rebuilds the image automatically: the `.def` is compared with the copy of it that is kept in the `.sif`.
- **Agents survive a dropped connection.** Claude runs inside tmux, one session per directory, so you can detach, log out and reattach later (on the same node; with [euler-tunnel](https://docs.hpc.ethz.ch/connections/euler-tunnel/), `ssh euler-tunnel` gets you back to it).
- **GPUs are available** via `--nv`, e.g. for the Boltz-2 run in [`example/`](example/).
 The container also runs in a clean environment, so host variables such as `OPENAI_API_KEY` are not visible.

## Install
Check out `euler-vibe` to e.g. your home directory and add its `bin/` to your `PATH`:
```
git clone https://github.com/jurgjn/euler-vibe.git ~/euler-vibe
echo 'export PATH=$HOME/euler-vibe/bin:$PATH' >> ~/.bashrc
```

## euler-claude
[`euler-claude`](bin/euler-claude) runs [Claude Code](https://www.npmjs.com/package/@anthropic-ai/claude-code) in a container, in its own tmux session for the current directory:
```
cd /path/to/project
euler-claude                   # start Claude, or reattach to this directory's session
euler-claude --bind /some/dir  # add extra mount to the container
```

Run `euler-claude` on a compute node with additional [local scratch](https://docs.hpc.ethz.ch/hardware/storage/#tmp). 
The best way to get an interactive job on a compute node is [euler-tunnel](https://docs.hpc.ethz.ch/connections/euler-tunnel/).
Run `euler-tunnel start` on a login node to submit a job, e.g.:
```
euler-tunnel start --time=8:00:00 --tmp=50G
```
then connect to the interactive node from your laptop with `ssh euler-tunnel`

## Per-project configuration in `.euler-vibe/`

All optional, in the directory that you start `euler-claude` from. [`example/`](example/) uses all of them:

| Path | Purpose |
| --- | --- |
| `.euler-vibe/mounts` | Extra bind mounts, one `src[:dst[:opts]]` per line (see below) |
| `.euler-vibe/euler-claude.sif` | Project image used instead of [`sandboxes/euler-claude.sif`](sandboxes/euler-claude.def); needs `claude` on `PATH` |
| `.euler-vibe/euler-claude.def` | Definition that the project image is built (and rebuilt) from |
| `.euler-vibe/overlays/euler-claude.img` | Persistent overlay image, created automatically |

[`example/.euler-vibe/mounts`](example/.euler-vibe/mounts) makes the group's shared data available read-only:
```
/cluster/project/alphafold/alphafold3::ro    # empty dst: same path inside
/cluster/project/beltrao/shared::ro
/cluster/work/beltrao/shared::ro
```
Other forms:
```
/cluster/work/beltrao/jjaenes/data           # read-write, same path inside
~/scratch:/scratch:ro                        # different path inside
${DATA}/*.parquet::ro                        # one mount per match
```
`$VAR` and `${VAR}` are taken from the environment, `~` is your home, relative paths are relative to the project directory. Every listed path must exist (globs may match nothing), and mistakes are reported before the tmux session starts.

A mount alone doesn't tell the agent what is in it. [`example/AGENTS.md`](example/AGENTS.md) describes the three directories above: their layout, file formats, and what not to do with them. It also describes the software installed in the container and how to use it. Copy the relevant sections into the project's own `AGENTS.md`/`CLAUDE.md`.

[`example/.euler-vibe/euler-claude.def`](example/.euler-vibe/euler-claude.def) is the standard [`sandboxes/euler-claude.def`](sandboxes/euler-claude.def) with a block of project-specific additions: Boltz-2 in its own venv with `boltz` on `PATH`, and `gemmi` and `rdkit` in the default Python. To start a project image of your own, copy the standard `.def` into `.euler-vibe/` and add to it.

Add `.euler-vibe/overlays/` and `.euler-vibe/*.sif` to the project's `.gitignore`, as in [`example/.gitignore`](example/.gitignore).

## Example: Boltz-2 on ABL1 + imatinib

[`example/`](example/) started out with only the mounts, `AGENTS.md` and the standard `.def`. Claude was asked to

> Set up boltz2 in this container an run a small example, e.g. imatinib into ABL1

Following `AGENTS.md`, Claude used the group's precomputed AlphaFold 3 MSA for ABL1 instead of an MSA server. It cropped the MSA to the kinase domain ([`scripts/crop_af3_msa.py`](example/scripts/crop_af3_msa.py)), predicted the complex with 5 samples plus its binding affinity, and compared the models with crystal structure 2HYY from the copy of the PDB in the AF3 databases ([`scripts/compare_to_xtal.py`](example/scripts/compare_to_xtal.py)). [`abl1_imatinib/run.sh`](example/abl1_imatinib/run.sh) reruns all three steps. On one RTX 4090 it takes ~4 minutes:

| | |
| --- | --- |
| Confidence (best model) | confidence 0.956, ipTM 0.982, ligand ipTM 0.982, pLDDT 0.949 |
| Affinity | binder probability 0.73, predicted IC50 ~80 nM (measured: ~10-600 nM) |
| vs. crystal 2HYY (263 CA pairs) | protein CA RMSD 0.58-0.64 Å, ligand RMSD 0.31-0.56 Å |

ABL1-imatinib structures are in Boltz-2's training data, so this checks the setup rather than benchmarking the model.

The first attempt installed Boltz into a venv in the project directory and ran into the following problems:
- Triton failed to compile its GPU kernels because the system Python has no `Python.h`.
- The venv and Boltz cache added ~15 GB in ~85k files to `/cluster/project`.
- The shared Boltz-2 weights turned out to be in AF3 format, so native Boltz couldn't load them.
- The local PDB mirror was incomplete.

These lessons are now in the project's `.def` (Boltz on a uv-managed Python, in the image) and in `AGENTS.md` (where the cache goes, which shared data does and doesn't work), so the next session starts from there.

## Writing skills

Four skills in [`home/euler-claude/.claude/skills/`](home/euler-claude/.claude/skills/) edit English prose for human readers. Because `~/.claude` is shared, they work in every project: type a skill's name as a slash command, e.g. `/edit-for-readers README.md`, or ask Claude to use it. Each skill returns the edited text with a short list of its changes, and each names its sources.

| Skill | What it fixes | Sources |
| --- | --- | --- |
| [`edit-for-clarity`](home/euler-claude/.claude/skills/edit-for-clarity/SKILL.md) | Six sentence patterns that slow readers down and that AI models overuse: rare word combinations, human verbs for things, nouns used as verbs, a missing "that", stacks of nouns, and long gaps between related words | Clark, Martin & Mahowald (2026) |
| [`edit-for-lucidity`](home/euler-claude/.claude/skills/edit-for-lucidity/SKILL.md) | Terms and explicitness: the same word for the same thing, no ambiguous "this", and every term explained before it is needed | McIntyre's lucidity principles (1997–1998) |
| [`edit-for-coherence`](home/euler-claude/.claude/skills/edit-for-coherence/SKILL.md) | Paragraphs in the standard format for scientific writing: one point per paragraph, stated in the first sentence and closed by a conclusion, with old information before new | Strunk (1920), Gopen & Swan (1990), Mensh & Kording (2017), Plaxco (2010), Carandini (2022) |
| [`edit-for-readers`](home/euler-claude/.claude/skills/edit-for-readers/SKILL.md) | All three in one top-down pass: paragraphs, then terms, then sentences | The three skills above |

## Other scripts

- [`euler-qwen27b`](bin/euler-qwen27b): the same setup for [pi](https://github.com/earendil-works/pi) against a locally served Qwen model (`euler-qwen27b help`). Claude's skills, including the [writing skills](#writing-skills), are linked to pi's `~/.pi/agent/skills`
- [`euler-inkling`](bin/euler-inkling): the same for pi against [Inkling 2 Mini](https://huggingface.co/thinkingmachines/Inkling-2-Mini), served with llama.cpp (`euler-inkling help`)
- [`euler-sandbox`](bin/euler-sandbox): the container wrapper on its own, e.g. `euler-sandbox exec image.sif bash`
- [`claude-mobile`](bin/claude-mobile), [`claude-launch`](bin/claude-launch): an earlier Claude Code setup, with an interactive launcher and [Happy](https://github.com/slopus/happy) for remote control

## See also
- https://github.com/evocellnet/ai-hackathon - notes from the group's AI hackathon: setting up euler, the group's shared data, requesting a GPU node, and options for running Claude Code sandboxed on euler
- https://github.com/DennisGankin/vibe-tunnel - VS Code and Claude Code in an apptainer container in a Slurm job on euler, opened from your laptop through a VS Code tunnel
- https://github.com/juliabuhmann/euler_agents - Claude Code in a singularity container on euler with only explicitly mounted directories, interactively in tmux or as unattended Slurm batch jobs that write a report
