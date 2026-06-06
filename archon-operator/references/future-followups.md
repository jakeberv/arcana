# Archon Follow-Ups From Long-Running Existing-Repo Launches

These are concrete product and workflow gaps exposed by launching a long-running campaign from an already-existing remote repo.

## Product Gaps Closed

- Output discovery now supports declared outputs and `output_exists` checks that point outside the remote workdir. Absolute output paths are discovered directly instead of failing with a `Path.relative_to(...)` error, while relative patterns are still constrained to the remote workdir.
- `run` and `offload` now support `workspace_source=remote-existing`, which reuses an existing remote workdir while still creating a real Archon job handle.
- `offload sync` now provides a first-class sync-only workflow for refreshing a persistent remote workspace before a managed launch.
- `offload sync` now supports narrow verified patch syncs through `--only-path` and `--verify-path`, which closes the old “broad sync with weak confirmation” gap for unmanaged remote workspaces.
- `exec --detach` now returns a durable per-host `operation_id` plus remote PID, cwd, tmux session name, and remote state/log paths in machine-readable form.
- Detached `exec` now returns after the background-session handshake instead of waiting on the remote runtime.
- `watch`, `diagnose`, `recover`, `retry`, and `reconcile` can now refresh detached exec launches from remote `state.json` / `exit.json` and live log tails.
- `cancel` now accepts either a `job_id` or an offload `task_id`, so prelaunch tasks can be cancelled without direct SQLite surgery.
- `remote-existing` planning now warns when the reused workdir is not a Git checkout, which closes the provenance blind spot that previously let stale unmanaged trees look normal.
- `job show`, `job status`, `watch`, and `logs --tail` now expose `job_activity`, which summarizes live remote process visibility, aggregate CPU usage, and recent log freshness for quiet long-running jobs.
- `dashboard --json` now exposes compact `fleet`, `placement`, and normalized `issues` fields alongside host, job, recent-failure, orphaned-job, and warning rows, so it can serve as an operator attention snapshot before deeper `hosts` or `job` queries.

## Remaining Operator Rules

- Prefer `offload` or `run` with `workspace_source=remote-existing` when the user will want `watch`, `retry`, `recover`, or a real `job_id`, even if the command itself could run in an existing repo.
- If local code changed and the next managed run should still reuse the same remote workspace, refresh that tree with `offload sync` before launching from `workspace_source=remote-existing`.
- If the reused remote workspace is not a Git checkout or only a few files changed, prefer narrow verified sync (`offload sync --only-path ... --verify-path ...`) before launching from `workspace_source=remote-existing`.
- Use `exec --detach` only when the user accepts weaker lifecycle tracking keyed by `operation_id` instead of `job_id`.
- Prefer `--script-file` or `--stdin` over a complex detached `--command` string for multi-step remote launches.
- Always report the absolute remote output root separately from the repo path.
- When monitoring a managed run that writes to an absolute output root outside the repo tree, verify the remote summary files directly if the controller still shows `result_status=pending` after a zero exit. That combination is now less likely, but it remains the right triage pattern if output discovery ever looks suspicious again.

## Historical Evidence

- A campaign launched through `exec + nohup` can run correctly on the remote host.
- That older pattern did not produce an Archon job or a durable managed handle.
- The practical lesson remains: do not use `exec + nohup` as the default workaround now that Archon has both `workspace_source=remote-existing` and `exec --detach`.
- A real managed offload writing to `/home/<remote-user>/<workspace-root>/<output-tree>/...` exposed an output-discovery bug where absolute paths outside the remote workdir triggered `ValueError: ... is not in the subpath of ...`. The fix was to support absolute discovery targets directly and keep the workdir boundary only for relative patterns.
