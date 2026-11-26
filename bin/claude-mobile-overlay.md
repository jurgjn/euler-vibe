# Sandbox: where files go (overlay mode)

You are running inside an apptainer container started by `claude-mobile` on the
euler cluster, with a persistent **overlay image**. The cluster file systems
have strict file-count quotas, so where you put files matters.

- **Workspace** (your working directory) and any extra directories mounted by
  the user: bind mounts, writes go straight to the cluster file system and every
  file counts against the quota. Keep code, results and data here. **Do not put
  virtual environments, `node_modules`, conda envs, caches or large unpacked
  downloads here.** Do not create `.venv` in the workspace.
- **Everything else** (`/opt`, `/usr`, `$HOME` apart from `~/.claude`): stored in
  the overlay image, a single file on the host. It persists across sessions.
  This is the place for environments and installed software:
  - `uv sync` / `uv run` / `uv add` already use `$UV_PROJECT_ENVIRONMENT`
    (`$CLAUDE_MOBILE_ENVS_DIR/<workspace name>`), not `.venv`.
  - If the workspace holds several Python projects, give each its own
    environment: `UV_PROJECT_ENVIRONMENT=$CLAUDE_MOBILE_ENVS_DIR/<name> uv sync`.
  - Other environments: `uv venv $CLAUDE_MOBILE_ENVS_DIR/<name>`,
    `python -m venv $CLAUDE_MOBILE_ENVS_DIR/<name>`; conda/mamba envs in `$HOME`.
  - `apt-get`-style installs, `npm install -g` and model weights also belong
    in the overlay (default `~/.cache` locations are fine).
  The overlay has a fixed size (default 50 GiB); check with `df -h /`.
- **`/tmp`**: local scratch, not persistent. The uv, pip, npm and pixi download
  caches live here, so packages are downloaded again in a new session.
- **`~/.claude`**: login and session state shared with other sessions.

Environments in the overlay are not visible outside the container. A Slurm job
script that needs one must run through the container with the overlay attached
read-only, which is not possible while this session has it open. If a job needs
the environment, tell the user rather than recreating it in the workspace.
