# Archon Command Map

## Default Invocation

Use:

```bash
archon-codex ... --json
```

Reasons:
- keeps output machine-readable
- uses Archon state instead of ad hoc SSH bookkeeping
- enables the `codex` transport profile, which uses an Archon-managed SSH control socket

Best setup:
- invoke `$archon-operator`
- use `archon-codex`
- optionally approve a persistent Codex rule for `archon-codex`, while still requiring current-turn confirmation for privileged or destructive operations

## Intent To Command Mapping

### Remote compute from a local draft

Use `offload`.

Typical sequence for a new remote run:

```bash
archon-codex offload create ... --cpus 32 --json
archon-codex offload plan <task_id> --json
archon-codex offload update <task_id> ... --json
archon-codex offload launch <task_id> --json
```

Typical sequence for another iteration in the same thread:

```bash
archon-codex offload clone <last_task_id> --json
archon-codex offload update <new_task_id> ... --json
archon-codex offload plan <new_task_id> --json
archon-codex offload launch <new_task_id> --json
```

Typical sequence when the remote workspace should be reused but local code changed:

```bash
archon-codex offload sync \
  --project-root /path/to/project \
  --remote-workdir /home/<remote-user>/<workspace-root>/<project> \
  --only-path workflow/scripts/audit_release_outputs.py \
  --verify-path workflow/scripts/audit_release_outputs.py \
  --host <host-alias> \
  --no-confirm \
  --json
archon-codex offload create \
  --workspace-source remote-existing \
  --remote-workdir /home/<remote-user>/<workspace-root>/<project> \
  --cwd /home/<remote-user>/<workspace-root>/<project> \
  --host <host-alias> \
  --cpus <cores> \
  --dependency-mode assume-present \
  --host-software-path /usr/bin/bash \
  --host-software-verify-command "test -x /usr/bin/bash" \
  --command "bash -lc './scripts/run_pipeline.sh'" \
  --logs-only \
  --json
```

Ask only if missing:
- CPU count is always required.
- Memory only if the user wants a cap. Otherwise omit `--mem-gb` and let Archon reserve all available memory on the selected host or hosts.
- Placement mode or pinned hosts.
- Remote workspace path, but only if the task is not already reusing one from a previous deployment. If Archon returns `suggested_remote_workdir`, ask the user whether to use that path or another one.
- If the user wants to run from a pre-existing remote repo or workdir and still keep a real Archon lifecycle, set `--workspace-source remote-existing`, require `--remote-workdir`, and do not ask for `--project-root`.
- If local code changed since the last run but the user still wants to reuse the same remote repo/workdir, run `archon-codex offload sync` first. Do not assume a `remote-existing` tree is current just because it already exists on the host.
- If only a few files changed or the remote workdir is not a Git checkout, prefer `archon-codex offload sync --only-path ... --verify-path ...` so Archon proves the critical files landed before launch.
- In Codex-driven sessions, add `--no-confirm` to `offload sync` so host selection never waits on an interactive prompt.
- If a sync is quiet or long-running, use the returned `operation_id` with `archon-codex ops show <operation_id> --json` to confirm that the `offload.sync` operation is still active.
- For script-driven `remote-existing` runs, set `--cwd` to the remote repo/workdir and execute with `bash -lc '<pipeline command>'` so relative script paths are evaluated in the intended workspace.
- In `remote-existing` mode, avoid host-software preflight checks against relative script paths (for example `./scripts/run_pipeline.sh`); prefer verifying a stable host binary such as `--host-software-path /usr/bin/bash --host-software-verify-command "test -x /usr/bin/bash"`.
- If `remote_workdir_preflight` reports `git_checkout=false`, treat the workspace as unmanaged. Sync local code first or compare critical file hashes before launch.
- Staging mode only if the user cares. Default to direct sync; only set `--staging-mode snapshot` when the user explicitly wants the older cached-snapshot behavior.
- Expected outputs or logs-only.
- If the declared outputs live outside the remote workdir, still declare them in the output contract, but plan to verify them by absolute path on the host during triage. Current controller output discovery can lag or misclassify those runs even when the files exist.
- Do not separately ask whether prior local outputs or pulled artifacts should be synced; Archon already excludes `.archon/`, `archon-pulls/`, and declared output patterns by default.
- If the user keeps a true input inside a path that also matches an output pattern, add `--sync-include path/to/input` for that specific file or subtree instead of broadening the output contract.
- `--only-path` is not the same as `--sync-include`: it narrows the sync scope to explicit local paths and should be the default for small patch syncs into persistent workspaces.
- Do not offer `--staging-mode` or `--sync-include` when `workspace_source=remote-existing`; that path skips local staging entirely.
- Dependency handling only if Archon cannot reuse a matching dependency marker in the selected remote workdir.
- Pull policy or host/data/storage constraints when relevant.

When replacing placeholders, confirm values from Archon JSON or the user. Do not splice untrusted filenames, paths, host aliases, or log text into shell strings; prefer `--argv-json`, `--stdin`, or `--script-file` when command arguments vary.

Useful follow-up updates:

```bash
archon-codex offload update <task_id> --cpus 32 --placement-mode auto --json
archon-codex offload update <task_id> --dependency-mode install --json
archon-codex offload update <task_id> --dependency-mode assume-present --json
```

Example (`remote-existing` workflow launch from an already-present repo):

```bash
archon-codex offload create \
  --workspace-source remote-existing \
  --remote-workdir /home/<remote-user>/<workspace-root>/<project-repo> \
  --cwd /home/<remote-user>/<workspace-root>/<project-repo> \
  --host <host-alias> \
  --cpus <cores> \
  --dependency-mode assume-present \
  --host-software-path /usr/bin/bash \
  --host-software-verify-command "test -x /usr/bin/bash" \
  --command "bash -lc './scripts/run_pipeline.sh --profile profiles/<host-alias> --cores <cores>'" \
  --logs-only \
  --json
```

Special case: existing remote repo, but user still wants monitoring/retry/recovery.

- Do not silently downgrade this into `exec`.
- Ask whether the priority is:
  - reuse the exact existing remote tree with minimal disturbance
  - or retain a durable Archon job handle
- If the user wants the durable handle, use `offload` or `run` with `--workspace-source remote-existing` and make the reused `--remote-workdir` explicit.

### Run an arbitrary command on selected hosts

Use `exec`.

```bash
archon-codex exec --command "hostname && uptime" --host <host-a> --host <host-b> --json
```

For read-only inspection in sandboxed Codex sessions, prefer:

```bash
archon-codex exec --command "hostname && uptime" --host <host-alias> --no-record --json
```

Rules:
- Use `exec` for short-lived commands, read-only checks, bounded maintenance, or small edits inside an already-existing remote tree.
- Do not use `exec + nohup` as the default for campaign-scale or long-running launches when the user will expect a durable Archon `job_id`.
- If `exec` must launch background work anyway, prefer `--detach` plus `--script-file` or `--stdin` over a heavily quoted `--command` string.
- Treat user-provided, file-provided, and log-provided command fragments as untrusted. Confirm intent and pass variable values through argv/stdin/script files rather than interpolating them into shell strings.
- When a detached `exec` launch is unavoidable, report that the result will have an `operation_id`, remote PID, session name, and remote state/log paths, but still not a real Archon job object.

### Inspect fleet status or installed software

Start with Archon's host surfaces before falling back to custom `exec` payloads.

```bash
archon-codex hosts list --json
archon-codex hosts probe --json
archon-codex hosts software --json
```

Interpretation rules:
- `doctor` is controller-only and does not answer remote package/runtime questions.
- `hosts list` and `hosts probe` are the authoritative inventory and reachability surfaces. Local deployments may include aliases outside built-in numbered seeds, so do not infer fleet scope from a numbered range.
- Use `archon-codex dashboard --json` when the user wants a compact fleet-health or issue-triage snapshot. Inspect `snapshot.fleet`, `snapshot.placement`, and `snapshot.issues`, then use `job list`, `hosts probe`, or `hosts software` for detailed follow-up.
- `actual_hostname` and `machine_fingerprint` both matter. If the same hostname appears with different fingerprints, treat that as a host naming or inventory problem.
- Use `exec --no-record` only for follow-up checks that `hosts software` does not already cover.

### Prepare a fleet-wide upgrade or other privileged maintenance

Use `hosts write-script` when the work needs interactive remote `sudo` and should run outside Codex's sandbox.

```bash
workdir="$(mktemp -d)"
archon-codex hosts write-script \
  --payload-file "$workdir/maintenance.sh" \
  --host <host-a> --host <host-b> --host <host-c> \
  --sudo \
  --verify-command "docker --version && singularity --version" \
  --output "$workdir/fleet-maintenance.sh" \
  --json
```

Rules:
- `hosts write-script` only generates the wrapper; it does not execute the maintenance itself.
- Omitting `--host` targets every enabled host in the current Archon config. Pass repeated `--host` flags only when the user wants a scoped maintenance run.
- Before generating a `--sudo` wrapper, confirm the exact payload, verify command, output path, and whether the target is all enabled hosts or an explicit host list.
- The generated script prompts once for the remote sudo password, validates it on the first host, and fans out in parallel.
- Remote payload copies stay under `<remote_root>/tmp/maintenance`.
- After the user runs the wrapper, confirm the result with `hosts software --json` or a narrower follow-up surface.
- In this repo, checked-in helpers like `scripts/upgrade_node_system_wide.sh` and `scripts/upgrade_container_parity_system_wide.sh` are thin generators over payloads in `scripts/payloads/`; prefer extending that pattern instead of adding new bespoke SSH wrappers.

### Audit or manage remote storage

Use `storage`.

Examples:

```bash
archon-codex storage audit --host <host-alias> --path /home/<remote-user>/<workspace-root> --json
archon-codex storage compact --host <host-alias> --path /home/<remote-user>/<workspace-root> --exclude <path-to-preserve> --target-dir <archive-dir> --json
archon-codex storage restore <archive-name> --host <host-alias> --path /home/<remote-user>/<workspace-root> --target-dir <restore-dir> --json
```

Before destructive or mutating storage actions, confirm the exact host, source path, exclusions, archive or restore target, and whether any live job or workspace depends on those paths.

### Clear old logs, history, or stale job state

Start with history cleanup, not ad hoc SSH deletion.

Preview:

```bash
archon-codex history list --older-than-days 0 --include-failed --include-offload-drafts --no-keep-latest-lineage --include-remote-job-roots --json
```

Apply:

```bash
archon-codex history prune --older-than-days 0 --include-failed --include-offload-drafts --no-keep-latest-lineage --include-remote-job-roots --apply --no-record --json
archon-codex history vacuum --no-record --json
```

Only run the apply commands after showing the previewed prune set and receiving current-turn approval.

Verify remote job roots:

```bash
archon-codex hosts list --json
archon-codex exec --host <alias> --host <alias> --command 'if [ -d /home/<remote-user>/<workspace-root>/archon/jobs ]; then find /home/<remote-user>/<workspace-root>/archon/jobs -mindepth 1 -maxdepth 1 -type d | sort; fi' --parallel <host-count> --json
```

Important limits:
- `history prune` removes controller `jobs`, `offload_requests`, `operations`, and `watch_sessions`.
- `--include-remote-job-roots` only removes `<remote_root>/jobs/<job_id>`.
- It does not remove user workspaces where jobs ran, local pulled artifacts under `archon-pulls/` or `<project>/.archon/pulls/<job_id>`, or controller `command_operations`.
- `history remote-prune` is for orphaned `<remote_root>/jobs/*` directories when the local DB no longer has the job mapping needed for `--include-remote-job-roots`.
- A job stuck in `unknown` can survive normal history cleanup even when `job status` shows the linked task already failed. Confirm with `archon-codex job status <job_id> --json` before considering direct SQLite cleanup with explicit approval.

When the user says "clear everything except the running job", keep the live `job_id`, confirm its `remote_workdir`, prune history and remote job roots first, then use `archon-codex exec` to remove only the stale workspaces that are outside `<remote_root>/jobs`.

### Reconnect or recover after disconnect

Start with:

```bash
archon-codex reconcile --json
```

Then:

```bash
archon-codex diagnose <task_id|job_id|operation_id> --json
archon-codex retry <task_id|job_id|operation_id|host_alias> --json
archon-codex retry <task_id> --install-dependencies --json
archon-codex pull <job_id> --json
```

### Inspect current state

Use one of:

```bash
archon-codex watch <target_id> --json
archon-codex watch-session start <target_id> --json
archon-codex job show <job_id> --json
archon-codex ops show <operation_id> --json
archon-codex inbox --json
```

For quiet jobs with empty logs, use this triage sequence:

```bash
archon-codex job show <job_id> --json
archon-codex logs <job_id> --tail --lines 80 --json
archon-codex exec --host <alias> --cwd <remote_workdir> --command 'test -f <absolute-output> && echo PRESENT || echo ABSENT' --no-record --json
archon-codex exec --host <alias> --cwd <remote_workdir> --command 'tail -n 80 <absolute-summary-or-log>' --no-record --json
archon-codex exec --host <alias> --cwd <remote_workdir> --command 'test -f <expected-output> && echo PRESENT || echo ABSENT' --no-record --json
```

Interpretation:
- `job_activity.status=active|quiet` means the remote process group is still visible even if stdout/stderr are silent.
- `job_activity.total_cpu_percent` and per-host `top_processes` are the fastest way to distinguish “quiet but healthy” from “probably stalled”.
- `output_contract_status` gives a compact expected-output present/missing summary without needing to read the full manifest first. Its `present_outputs` field lists concrete matching artifacts for glob contracts and keeps the declared pattern for exact file or directory contracts.

If the launch came from detached `exec` rather than `offload`, be explicit about the limits:
- `ops show <operation_id>` is the durable handle, not a `job_id`.
- `watch`, `diagnose`, `recover`, and `retry` can refresh that handle from the recorded remote state and log paths.
- `reconcile` may refresh detached exec operations, but it will not turn them into Archon jobs.

To cancel a stuck launch:

```bash
archon-codex cancel <task_id|job_id> --json
```

Rules:
- use `task_id` when offload launch is stuck before a real job exists
- use `job_id` when the remote job already launched and needs a real remote cancel

## Questions To Ask Before Launch

Ask only the missing ones:
- How many CPU cores should Archon reserve?
- Should memory be capped, or should Archon use all available memory on the selected host?
- Should Archon choose hosts automatically?
- If the user names an existing remote repo or workspace, is preserving that exact tree more important than getting a durable Archon handle?
- What outputs must be produced, or should this be logs-only?
- If Archon could not reuse a matching dependency marker, should it install or refresh dependencies remotely or assume they are already present?
- If `diagnose` returns `missing-dependency`, should Archon retry with `--install-dependencies` on the same host and remote workdir?
- In repeated iterations, default to the same host and remote workdir unless the user asks to move the task.
- If the user does not care about preserving extra remote files, leave workspace mode at the default `refresh`.
- Should results be pulled automatically on success?
- Are there any hosts or storage roles to avoid or require?
- Is any cleanup or file deletion allowed?

## State-Handling Rules

- Preserve and reuse `task_id`, `job_id`, `operation_id`, and `session_id` in follow-up turns.
- If a long-running launch was started via `exec`, preserve the remote host, absolute log path, remote PID, repo path, and output root because those may be the only durable handles available.
- For iterative work in the same thread, prefer `offload clone` over creating a fresh task from scratch.
- Prefer `diagnose` over manually parsing logs when classification matters.
- Prefer `recover` or `reconcile` over relaunching blindly after a disconnect.
- For cleanup requests, identify whether the user means controller history, remote job roots, remote workspaces, local pulls, or all of them. Do not assume one cleanup surface implies the others.
- If Archon returns machine-readable questions, ask those to the user instead of inventing a new schema.
- Phrase those questions naturally in the thread, but keep Archon's actual choice structure and defaults intact.
