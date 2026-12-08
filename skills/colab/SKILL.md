---
name: colab
description: Run GPU/CPU compute on Google Colab via the `colab` CLI and persist artifacts/checkpoints/datasets to Hugging Face Hub via `hf`. Use whenever running remote Colab jobs, managing Colab sessions, or persisting Colab outputs so data survives VM teardown.
---

# Colab + Hugging Face Persistence Workflow

Use **Colab** as ephemeral compute (`colab` CLI) and **Hugging Face Hub** as persistent storage (`hf` CLI).

## Core Rules
- **Always name sessions (`-s <name>`)** and **always `colab stop -s <name>` when finished** — idle VMs burn compute units.
- **Kernel state persists** across `colab exec` calls in the same session (default cwd: `/content`). Build incrementally; use `colab restart-kernel -s <name>` to reset state without losing the VM.
- **Keepalive heartbeat for background jobs**: `colab exec` has a ~60s default timeout, so long jobs (training, large data generation/uploads) must be launched in the background (`nohup ... > log 2>&1 &`). However, Colab reclaims VMs if the Jupyter kernel stays idle for ~20+ minutes — even while OS background processes are busy. **Always send a lightweight `colab exec -s <name>` heartbeat at least every 5 minutes** (e.g., checking `nvidia-smi` / log tail or `print("ping")`) while any background job is running, and sync checkpoints/results to HF incrementally as milestones finish.
- **Never run interactive TTY commands** (`colab repl`, `colab console` without piped stdin, `colab drivemount`, `colab auth`) — they hang in non-interactive shells.
- **Never print, echo, or hardcode HF tokens** in scripts, CLI args, or logs.

## Colab CLI Quick Reference

```bash
# Inspect sessions & compute balance
colab sessions
colab usage

# Create session (CPU default; GPUs: T4, L4, G4, A100, H100; TPUs: v5e1, v6e1)
colab new -s <name> --gpu T4

# Install packages & run code
colab install -s <name> transformers accelerate huggingface_hub
colab exec -s <name> -f script.py          # run local script on remote VM
colab exec -s <name> <<'EOF'               # inline Python
print("hello")
EOF

# File transfer
colab upload -s <name> ./local_file /content/remote_file
colab download -s <name> /content/remote_file ./local_file

# One-shot auto-cleanup job (new + exec + stop)
colab run --gpu T4 script.py arg1

# Inspect & teardown
colab status -s <name>
colab log -s <name> -n 20
colab stop -s <name>
```

## Persistence Workflow (Colab ↔ Hugging Face Hub)

Colab disks are wiped on disconnect or `colab stop`. Push valuable outputs directly from Colab to a private HF repo so large files never bottleneck on local bandwidth.

### 1. Prepare HF Repo (Local)
```bash
hf auth whoami
hf repos create <user>/<repo> --type dataset --private --exist-ok   # or --type model
```

### 2. Provision Colab & Sync HF Auth Safely
```bash
colab new -s <name> --gpu T4
colab exec -s <name> <<'EOF'
import os; os.makedirs("/root/.cache/huggingface", exist_ok=True)
EOF
colab upload -s <name> ~/.cache/huggingface/token /root/.cache/huggingface/token
```
`huggingface_hub` on Colab automatically reads `/root/.cache/huggingface/token` — no token ever appears in code or logs.

### 3. Run Work & Push Directly to HF Hub (On Colab)
```python
import os
from huggingface_hub import HfApi

# ... generate /content/output or checkpoints ...
api = HfApi()
api.upload_folder(  # or api.upload_file(...)
    folder_path="/content/output",
    path_in_repo="runs/run_001",
    repo_id="<user>/<repo>",
    repo_type="dataset",  # or "model"
    commit_message="Save run_001 from Colab",
)
# Clean up token on VM when done
if os.path.exists("/root/.cache/huggingface/token"):
    os.remove("/root/.cache/huggingface/token")
```
*(For `transformers.Trainer`, set `push_to_hub=True, hub_model_id="<user>/<repo>", hub_private_repo=True` to auto-push checkpoints.)*

### 4. Destroy VM & Verify Locally
```bash
colab stop -s <name>
colab sessions
hf download <user>/<repo> runs/run_001/metrics.json --repo-type dataset --local-dir ./results
```

## Troubleshooting
- **GPU creation hangs or returns 503**: Re-run with `colab --logtostderr new ...` to verify; switch to another GPU tier (e.g., `L4` → `T4`) or CPU.
- **Session shows `[?]` in `colab sessions`**: Started in the browser, not tracked by CLI; `colab stop` cannot terminate it — user must close it in Colab web UI (*Manage sessions*).
- **401/404 on `exec`**: Backend reclaimed the VM; run `colab sessions` and recreate with `colab new`.
