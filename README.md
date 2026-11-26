# euler-vibe

An attempt at sandboxing codex on euler with singularity, see [speedrun-codex.ipynb](speedrun-codex.ipynb) for setup and example usage.
- All codex sandboxing is disabled, should be able to run for longer periods as an agent
- `codex-eu` script runs Codex in a singularity container with the following mount points:
    - Current working directory
    - `/home` mounted to `~/euler-vibe/home/codex-eu` to store authentication tokens, session info, etc
    - `/tmp` mounted to a unique sub-directory under local scratch (`$TMPDIR`)
- On the first run, log in with "Sign in with Device Code". The authentication token is then kept between sessions
- There's unrestricted access to network/GPU, please use accordingly and/or adjust as needed..

## Mobile-enabled Codex setup via Happy:
```
codex-mobile --auth
codex-mobile
```

`codex-mobile` uses the same `singularity` flags, GPU access, `/home`, `/tmp`, and `/workspace` mounts as `codex-eu`, but starts `happy codex` inside the container so the session can be picked up from the Happy mobile or web app.

`codex-mobile --auth` shows the Happy pairing QR code from inside the container. After pairing, launch `codex-mobile` to start a Codex session that Happy can hand off to mobile. Session state, Happy pairing data, and Codex auth for this image are stored under `$CODEX_MOBILE_HOME` (see [script](bin/codex-mobile)).

`codex-mobile` also accepts repeated `--extra-bind SRC[:DEST]` and `--extra-read-bind SRC[:DEST]` wrapper flags before the subcommand so additional paths can be mounted read-write or read-only inside the container.

Happy's Quick Start guide was last updated on March 23, 2026 and still shows `npm install -g happy-coder`, but the current upstream Happy README now says the package moved to `happy`. This image builds Happy CLI `1.1.7` from the public `slopus/happy` source and applies a small local patch so `codex-mobile` can use a proxy-aware websocket agent on proxy-restricted clusters instead of assuming direct websocket connectivity.

## First run

A clone ships the container build recipes (`images/*.def`) but not the built images — a `.sif` is ~680 MB and is gitignored. Build one before anything can launch:

```
git clone https://github.com/jurgjn/euler-vibe.git
cd euler-vibe
module load eth_proxy          # the build pulls base layers from ghcr.io / docker.io
./setup.sh
```

`setup.sh` builds `images/claude-mobile.sif` and offers to add `bin/` to your `~/.bashrc`, so `claude-launch` works from any directory (the workspace defaults to wherever you invoke it). It is safe to re-run: an existing image is kept unless `--force`, and the PATH block is written once. Useful flags: `--no-build`, `--no-path`, `--low-mem` (if `mksquashfs` gets OOM-killed), `--rc FILE`, `-y`.

Without `setup.sh`, build by hand from the repository root — the recipe copies `images/patch-happy-force-polling.mjs` by relative path, so the working directory matters:

```
singularity build images/claude-mobile.sif images/claude-mobile.def
```

`claude-launch` checks for the image on startup and tells you how to build it if it is missing, rather than failing inside the container.

## Claude Code:

For an interactive setup, run `claude-launch`: an arrow-key menu that lets you pick the workspace, the home directory (persistent auth/session state), add read-only / read-write directories (with Tab completion) the agent may access, review the sandbox, and launch it. It just assembles the flags below and calls `claude-mobile`. Changing the home directory sets `CLAUDE_MOBILE_HOME` for the launched session, so you can keep isolated homes (separate logins, history, and Claude installs) per project or experiment.

The workspace is mounted inside the container at `/workspace` by default. **Change workspace mount point** offers two alternatives: `/<workspace directory name>` (e.g. `~/projects/my_proj` appears as `/my_proj`, so each project gets its own path and its own Claude session history), or the same full path as on the host (so absolute host paths inside the workspace keep working). Outside the launcher, set `CLAUDE_MOBILE_WORKSPACE_MOUNT` to `workspace` (default), `name` or `path`. A mount point that would shadow a container system directory or sit inside the container's `/home` or `/tmp` (`/usr`, `/tmp/x`, …) falls back to `/workspace`.

Setups you use often can be saved instead of retyped. **Save current config** stores the whole sandbox (workspace, mount point, home, mode, and every read-only / read-write bind) under a name you choose; **Reuse a saved config** lists them as `name (workspace)` and repopulates every field, so you can go straight to Launch. Saving over an existing name asks first, and defaults to keeping what is already there. Configs live in `${XDG_CONFIG_HOME:-~/.config}/claude-launch/configs` — a central directory, independent of the workspace — and can be moved to a shared location with `CLAUDE_LAUNCH_CONFIG_DIR`.

### Overlay: keeping envs and installs out of the file-count quota

Everything an agent installs otherwise lands as ordinary files on the cluster file system (a `.venv` is tens of thousands of files), and each one counts against the file-count quota. Two things keep that in check:

- **Download caches go to `/tmp`.** The container shellrc points the uv, pip, npm and pixi caches at `/tmp` (local scratch), in every mode. The first install of a session downloads its packages again.
- **Optional persistent overlay.** With an overlay, everything written outside the bind mounts (`/opt`, `/usr`, and `$HOME` apart from the login state) is stored in one sparse ext3 image file, which counts as a single file. Turn it on with **Change overlay** in `claude-launch` (saved in configs as `OVERLAY=`), with `claude-mobile --overlay-image FILE`, or with `CLAUDE_MOBILE_OVERLAY=workspace` (image at `<workspace>/.euler-vibe/overlays/claude-mobile.img`) or `CLAUDE_MOBILE_OVERLAY=FILE`. The image is created on first use with a size of `CLAUDE_MOBILE_OVERLAY_SIZE` (GiB, or e.g. `500M`, `1T`; default `50G`).

In overlay mode:

- `$CLAUDE_MOBILE_HOME` is no longer the whole container home. Only `.claude`, `.claude.json`, `.happy` and `.netrc` are mounted from it, so logins and session history are still shared; the rest of `$HOME` (`~/.cache`, `~/.local`, conda envs) lives in the overlay. `$HOME` inside the container is the same path as on the host rather than `/home`.
- uv project environments go to `/opt/envs/<workspace name>` (`UV_PROJECT_ENVIRONMENT`) instead of `.venv` in the workspace. A workspace with several uv projects should give each its own: `UV_PROJECT_ENVIRONMENT=/opt/envs/<name> uv sync`.
- [bin/claude-mobile-overlay.md](bin/claude-mobile-overlay.md) is mounted as `/etc/claude-code/CLAUDE.md`, telling Claude where environments and installs belong.

Limits: the workspace itself is still a plain bind mount, so a venv created there by hand still counts; only one running container can have an overlay image open for writing; environments in the overlay are invisible to plain Slurm jobs (run the job through the container with `--overlay FILE:ro` once the session is closed); and an existing `.venv` is not migrated, so rebuild it in the overlay (`uv sync`) and delete the old one.

To run directly:
```
claude-mobile
```

`claude-mobile` runs [Claude Code](https://www.npmjs.com/package/@anthropic-ai/claude-code) with the same `singularity` flags, GPU access, and `/home`, `/tmp` mounts as `codex-mobile`; the workspace is mounted at `/workspace` (or `/<directory name>`, or its full host path; see above). By default it starts `claude` directly (with `--dangerously-skip-permissions`, since the in-container sandbox does not run inside apptainer); Claude's own remote/web control can be used to attach from elsewhere.

The same image also bundles Happy CLI `1.1.8` (proxy-patched as above), so a Happy-controlled session is available too:
```
claude-mobile --auth     # one-time: pair this machine with Happy
claude-mobile happy      # start a Happy-controlled Claude session
```

Other subcommands: `claude`/`raw` (Claude directly), `shell` (plain container shell), `logs`, `doctor`, `netcheck`, `nodecheck`. Like `codex-mobile`, it accepts `--extra-bind SRC[:DEST]` and `--extra-read-bind SRC[:DEST]` wrapper flags before the subcommand. Auth, session state, and Happy pairing are stored under `$CLAUDE_MOBILE_HOME` (default `home/claude-mobile`), which is bound to the container's `/home` (see [script](bin/claude-mobile)).

### Keeping Claude up to date

Claude Code is `npm install`ed into the image at build time, but the image's `/usr` is read-only, so Claude's own auto-updater can't write there (it logs an `npm install_failed` and stays on the bundled version). To make updates work, the container shellrc bootstraps a **native, self-updatable** build under `$HOME/.local` (i.e. `$CLAUDE_MOBILE_HOME/.local`, which persists across sessions and image rebuilds) and puts it ahead of the bundled build on `PATH`:

- On first launch, if no native install exists yet, `claude install latest` runs once (safe before login; it only downloads the build). Afterwards `~/.local/bin/claude` shadows the bundled `/usr/bin/claude`.
- From then on `claude update` and the automatic updater work normally, because they write to the persistent `/home` rather than read-only `/usr`.

Each `CLAUDE_MOBILE_HOME` gets its own native install and update state. Rebuilding the image is still worthwhile occasionally to refresh Node, Happy, and system packages, which the Claude self-updater does not touch.

Build note: on proxy-restricted clusters the image installs `pnpm` via `npm` (corepack ignores the proxy) and sets `ELECTRON_SKIP_BINARY_DOWNLOAD=1` (Happy 1.1.8 added an electron package whose postinstall otherwise fetches a binary directly). If `mksquashfs` aborts at the final packing step under a tight job memory limit, cap it: `singularity build --mksquashfs-args "-processors 4 -mem 2048M" images/claude-mobile.sif images/claude-mobile.def`.

## See also
- https://github.com/rcarmo/agentbox
- https://github.com/uw-psych/ollama-container
