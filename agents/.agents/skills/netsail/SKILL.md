---
name: netsail
description: Run commands, long jobs, GPU work, and file edits on the netsail-1..5 research servers over SSH. Use when a task mentions netsail, "the servers", remote/GPU compute, or needs to run, monitor, or move data/code on a remote Linux box.
---

# Netsail servers

Five shared UCI research servers, reached over plain SSH from this Mac. Auth, users,
and keys are already in `~/.ssh/config` — always use the bare alias (`netsail-3`),
never pass keys, usernames, or full hostnames.

**Shared machines.** Other users run long jobs here. Be a good neighbor (see Rules).

## Fleet

| Host | Cores | RAM | GPUs | OS / Python | Notes |
|---|---|---|---|---|---|
| netsail-1 | 48 | 183G | – | 26.04 / 3.14 | |
| netsail-2 | 80 | 183G | – | 26.04 / 3.14 | `python3 -m venv` broken (no ensurepip) — use uv |
| netsail-3 | 80 | 183G | – | 26.04 / 3.14 | |
| netsail-4 | 80 | 183G | 2× A100 80GB | 26.04 / 3.14 | |
| netsail-5 | 256 | 1.1T | 4× H100 NVL 94GB | 24.04 / 3.12 | Disk nearly full: check `df -h ~ /scratch` before writing |

Storage: `~` is home (backed up-ish, keep code there). `/scratch` is large local
space per host — put datasets, checkpoints, and caches there under `/scratch/$USER/`.
Nothing is shared between hosts; copy data explicitly.

The canonical host list is `~/.config/netsail-top/servers.json` (read by `sail`).
If a host is added there, it is valid here too.

## 0. Connectivity — UCI VPN required

All hosts need the UCI VPN. Check before doing anything else:

```sh
ssh -o BatchMode=yes -o ConnectTimeout=8 netsail-1 true; echo $?
```

Exit `255` with a timeout → VPN is down. **Stop and ask the user to connect the UCI
VPN.** Do not loop retrying. Exit `255` with "Permission denied" → auth problem; report it.

## 1. Pick a host

```sh
~/.agents/skills/netsail/scripts/pick-host            # least-loaded CPU host
~/.agents/skills/netsail/scripts/pick-host --gpu      # host + freest GPU index
~/.agents/skills/netsail/scripts/pick-host --mem 200  # needs ≥200 GiB free RAM
```

It wraps `sail --json` (full live snapshot: cpu, load, mem, disk, gpus,
gpu_processes, per-process list). Use `sail --json` directly for anything finer.
If the user named a host, use that host.

## 2. One-off commands

```sh
ssh -o BatchMode=yes netsail-3 'cd ~/proj && git status'
```

Multi-line → heredoc, quoted delimiter so nothing expands locally:

```sh
ssh netsail-3 bash -s <<'EOF'
set -e
cd ~/proj
python3 -c 'import sys; print(sys.version)'
EOF
```

- Never `ssh -t`, never interactive programs (`top`, `htop`, `vim`, `less`, `python` REPL).
  Use `top -bn1 | head -30`, `ps`, `cat`, `sed -n`.
- Exit 255 = ssh failure. Anything else = the remote command's exit code.

## 3. Long jobs — always tmux

Anything that might run over ~1 minute goes in a detached tmux session with a log:

```sh
ssh netsail-4 "mkdir -p ~/logs && tmux new -d -s exp42 'cd ~/proj && CUDA_VISIBLE_DEVICES=1 python3 train.py 2>&1 | tee ~/logs/exp42.log'"
```

Monitor:

```sh
ssh netsail-4 'tmux ls'                          # alive?
ssh netsail-4 'tail -n 50 ~/logs/exp42.log'      # progress
ssh netsail-4 'tmux capture-pane -pt exp42 | tail -40'
ssh netsail-4 'tmux kill-session -t exp42'       # only your own sessions
```

Name sessions after the task. Always tell the user the host, session name, and log path.

## 4. GPUs (netsail-4, netsail-5 only)

```sh
ssh netsail-5 'nvidia-smi --query-gpu=index,memory.used,memory.total,utilization.gpu --format=csv,noheader'
```

- Pick a GPU with near-zero memory used. Pin it: `CUDA_VISIBLE_DEVICES=<idx>`.
- One GPU unless the user asks for more. Never take a GPU someone else is using.

## 5. Code and files

Your file-edit tools only touch local files. Edit locally, then sync:

```sh
rsync -az --delete --exclude .git --exclude __pycache__ --exclude .venv ./ netsail-3:~/proj/
```

Or, if the project is a git repo with a remote: commit + push locally, then
`ssh host 'cd ~/proj && git pull --ff-only'`.

- Read remote files: `ssh host 'sed -n 1,200p ~/proj/file.py'`.
- Remote in-place edits (`sed -i`) only for trivial one-liners; prefer the sync loop.
- Pull results back: `rsync -az netsail-3:~/proj/results/ ./results/`.
- Large data: `rsync -az --partial --info=progress2` (resumable). Never through `/tmp` on the Mac.

## 6. Python environments

System Python is 3.14 (3.12 on netsail-5); no conda; **uv is not installed**.

- Preferred: uv in user space (no sudo). It brings its own Python, so versions match
  across hosts and the netsail-2 ensurepip problem disappears. **Ask the user before
  installing it the first time:**
  ```sh
  ssh netsail-3 'curl -LsSf https://astral.sh/uv/install.sh | sh'   # → ~/.local/bin/uv
  ssh netsail-3 'cd ~/proj && ~/.local/bin/uv venv --python 3.12 && ~/.local/bin/uv pip install -r requirements.txt'
  ```
- Fallback (not netsail-2): `python3 -m venv .venv && .venv/bin/pip install ...`
- Never `pip install` into system Python, never `--break-system-packages`, never sudo.
- Put caches on scratch for big installs: `UV_CACHE_DIR=/scratch/$USER/uv-cache`,
  `HF_HOME=/scratch/$USER/hf`.

## Rules (shared machines)

- Check load/memory/GPU before starting anything heavy; don't start on a host that's already saturated.
- Never kill, renice, or signal processes you didn't start. Check with `ps -u $USER`.
- No `sudo`. No `rm -rf` outside your own project dirs and `/scratch/$USER/`.
- Don't fill disks — check `df -h` before writing anything over a few GB (especially netsail-5).
- Clean up finished tmux sessions and temp data you created.
