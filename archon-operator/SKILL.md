---
name: archon-operator
description: Operate the Archon SSH workstation orchestrator for remote compute offload, storage audits and compaction, fleet command execution, and reconnect or recovery workflows. Use when a user says to use Archon, offload a local draft to remote hosts, choose hosts and launch work with resource constraints, inspect or repair Archon-managed jobs, or manage files on Archon hosts through Archon instead of ad hoc SSH.
---

# Archon Operator

## Overview

Use Archon as the primary interface between Codex and the workstation pool. Prefer `archon-codex` for normal Codex-driven work. It enables Codex-safe transport defaults without changing the Archon workflow or adding any remote daemon.

At the start of a session, resolve the command in this order:

1. `command -v archon-codex`
2. `$HOME/.local/bin/archon-codex`
3. If no wrapper exists, ask the user for the local Archon checkout or install path, then run the underlying `archon` entrypoint with `ARCHON_TRANSPORT_PROFILE=codex`.

Check that the selected entrypoint is executable. If neither route works, report the missing prerequisite and continue with planning only. For remote work, use existing inventory or `hosts list --json` to check target configuration when uncertain. If SSH access needs verification, use `hosts probe` within the approved scope. Report access failures without changing credentials or expanding the target list.

If `archon-codex` is available, a persistent Codex approval rule can be useful for low-risk Archon invocations. Treat that as permission to use the Archon interface, not as blanket approval for destructive or privileged actions.

## Workflow

1. Classify the request.
- Local draft that should run remotely: use `offload`.
- One-shot command on one or more hosts: use `exec`.
- Long-running launches from an existing remote repo or workdir: prefer an Archon-managed path that preserves a durable handle. Do not default to `exec + nohup` if the user will need `watch`, `retry`, `recover`, or a real `job_id` later.
- Live fleet jobs: prefer `archon-codex job list --status running --json`. For host-level reservation ownership, use `archon-codex hosts probe --include-allocations --json`. Do not treat `history list` as the live fleet surface. If a controller/live mismatch is suspected, use `archon-codex reconcile --json` and compare `controller_running_jobs`, `fleet_discovered_running_jobs`, and `orphaned_jobs`.
- Fleet health or operator attention triage: use `archon-codex dashboard --json` for a compact snapshot with `fleet`, `placement`, `issues`, `hosts`, live jobs, recent failures, orphaned jobs, and warnings, then drill into `job` or `hosts` surfaces for exact lifecycle or inventory details.
- Fleet status, software inventory, or host identity checks: use `hosts list`, `hosts probe`, and `hosts software` before falling back to ad hoc `exec`. Treat `hosts list` and `hosts probe` as authoritative inventory; local configs may extend built-in numbered aliases, so do not assume a contiguous alias range.
- Fleet-wide maintenance or upgrades that need remote `sudo` prompts: use `hosts write-script` to generate a local wrapper, then have the user run that script outside Codex after confirming the exact scope.
- Disk audit, compaction, restore, or file movement under a managed path: use `storage`, with explicit approval before mutating storage.
- History, log, or stale-job cleanup: use `history` first, then `exec` only for workspace or pull cleanup that Archon history does not cover.
- Reconnect, inspect, or repair an existing Archon task or job: use `reconcile`, `watch`, `diagnose`, `recover`, or `retry`.
- Host discovery or placement questions: use `hosts probe` or `hosts recommend`.

2. Prefer the simplest invocation path.
- Default to `archon-codex ... --json`.
- Treat `task_id`, `job_id`, `operation_id`, and `session_id` as durable handles.
- Reuse stored Archon state instead of recomputing from ad hoc shell commands.
- In the same thread, prefer cloning the most recent launched offload task so repeated iterations stay on the same workstation and, when possible, the same remote workdir.
- When a cloned task needs a different output contract, replace it in one `offload update` by combining `--clear-outputs` with the new `--output` values. That keeps the cloned task aligned with the new run instead of leaving a stale or empty output contract behind.
- When cloning an offload, inspect inherited environment variables before relaunching. Prefer `archon-codex offload clone --no-env --json` for a clean clone, or `archon-codex offload update --clear-env ... --json` when the draft should keep only freshly declared env entries.
- Cloned or resumed offloads also inherit prior resource settings. Re-check inherited `cpus`, `mem_gb`, and host pinning before relaunching. If uncapped memory is intended, do not assume omitting `--mem-gb` on an `offload update` clears a previous cap; confirm the planned resources in JSON before launch or create a fresh task.
- Do not use `offload create --tag` as harmless descriptive metadata. In current Archon, tags can participate in placement and host eligibility; use the task title, goal, or notes for descriptions unless you intentionally want matching host or storage tags.
- If local code changed after the last remote run and the next run should reuse the same remote workspace, do not jump straight to `workspace_source=remote-existing`. Refresh that workspace first with `archon-codex offload sync ... --json`, or use a normal `local-project` offload so Archon stages current code at launch time.
- When the remote workspace is unmanaged or only a few files changed, prefer `archon-codex offload sync --only-path ... --verify-path ... --json` over a broad full-tree sync.
- If the user explicitly wants to reuse an existing remote repo, separate two questions:
  - should Archon manage the run as a real job with recovery and logs
  - or is a bare remote command acceptable
- If the answer is "manage it as a job", prefer `offload` or another Archon primitive that preserves a job handle over detached `exec`.

3. Ask only the missing execution questions before launch.
- CPU count is required for offload. Do not let Archon launch without an explicit CPU declaration.
- Memory is optional. If the user does not want a memory cap, omit `--mem-gb` and let Archon reserve all currently available memory on the selected host or hosts.
- Placement mode: automatic or pinned hosts.
- Remote workspace path once a host has been selected, unless the task is already reusing a prior deployment context. Archon may suggest a default like `/home/<remote-user>/<workspace-root>/<local-folder-name>`, but Codex should still ask the user to confirm or override it.
- Output contract: expected outputs or explicit `logs_only`.
- When the user cares about one concrete artifact inside a broader output tree, keep the output contract readable by declaring the directory outputs they want preserved and adding an explicit file-level `--success-check output_exists:<path>` for the sentinel file that proves completion.
- Dependency handling only when Archon cannot safely reuse a matching remote environment. Archon hashes explicit manifests such as `requirements.txt`, `pyproject.toml`, `renv.lock`, and `DESCRIPTION`, reuses a matching marker only after verifying the referenced environment still exists, and otherwise asks whether to install or refresh dependencies before launch.
- When the user says software is already installed on the host, treat it as host-provided software: ask for the exact binary or wrapper path, any verify command, and the files that still need staging. Use `assume-present` unless Archon is reusing an existing Archon-managed environment in that remote workdir.
- For R tasks, default install scope to `system-first` unless the user specifies `user`, `project`, or `custom`. Report the actual fallback chosen after preflight or install.
- For large parallel R campaigns, avoid concurrent `pkgload::load_all()` against the same source tree. Prefer installing once into the remote user's R library, such as `/home/<remote-user>/R/x86_64-pc-linux-gnu-library/<r-version>`, then run workers against the installed package. Before staging, clean or exclude local compiled artifacts such as `src/*.o`, `src/*.so`, `00LOCK*`, and `.Rcheck/`.
- For locked manifests such as `renv.lock` and exact-pinned `requirements.txt`, honor Archon's explicit `manifest` versus `latest` follow-up question instead of guessing.
- Pull policy, host/data constraints, or destructive cleanup approval only when relevant.

4. Let Archon own staging and dependency installation.
- `project_root` is the local tree Archon snapshots and rsyncs automatically.
- Archon stages source code and input data, not prior local run artifacts. It automatically excludes `.archon/`, `archon-pulls/`, declared output patterns, and common local R library / compiled-package artifacts when an R manifest is detected.
- For host-provided software, keep `project_root` limited to run-specific inputs, config, and wrapper scripts. Do not restage or rebuild the installed application unless the user explicitly asks for deployment.
- Use `workspace_mode=preserve` only when remote-only helper files or reference data inside the workspace must survive the next sync; otherwise keep the default `refresh` mirror behavior.
- If a real input file lives under a path that also matches a declared output pattern, use `--sync-include path/to/input` instead of weakening the default excludes for the whole tree.
- `remote_workdir` is the user-facing remote workspace where Archon materializes and runs the task on the chosen workstation. Archon job metadata still lives under `.../archon/jobs/<job_id>/...`.
- `workspace_source=remote-existing` is the preferred way to launch from a pre-existing remote repo or workdir when the user still wants a real Archon `job_id`. In that mode, `remote_workdir` is required, `project_root` is omitted, Archon skips snapshot preview and dependency auto-detection, and dependency mode defaults to `assume-present` unless the user explicitly chooses install or reuse.
- If the selected `remote-existing` workdir is not a Git checkout, treat that as an unmanaged tree. Archon will now warn about missing commit provenance; Codex should normally sync local code first or compare critical file hashes before launch instead of assuming the remote tree is current.
- For `workspace_source=remote-existing` launches that execute repo scripts, set `cwd` to the remote repo path and run via `bash -lc '<command>'` so relative script paths resolve in the intended workspace.
- For host-provided software verification in `remote-existing` mode, verify a stable host binary such as `/usr/bin/bash` instead of a relative repo script path like `./scripts/run_pipeline.sh`, which can fail preflight before cwd is applied.
- Archon defaults to `staging_mode=direct`, which syncs the local project straight into that remote workspace or rank workdir. Use `--staging-mode snapshot` only when the user explicitly wants the older cache-first path through `.../archon/snapshots/<snapshot_hash>`.
- Do not combine `workspace_source=remote-existing` with `staging_mode` or `sync-include`; Archon rejects that mix because there is no local staging step.
- `archon-codex offload sync` is the first-class sync-only path for persistent workspaces. It stages a local project into a chosen remote workdir without launching a job, which is the right repair step when the remote repo exists but code/config on the controller changed.
- For small patch syncs, use `--only-path` for the exact files or directories that changed and `--verify-path` for the exact files that must hash-match afterward. This is the preferred path for unmanaged `remote-existing` workdirs that are not Git checkouts.
- In Codex, prefer `archon-codex offload sync --no-confirm --json` so host confirmation does not leave the CLI session waiting on an unrendered prompt.
- Workspace sync defaults to `preserve`, which overlays the local tree into that workspace without deleting remote-only helper files or Archon-managed metadata like `.archon/`.
- `--only-path` requires preserve semantics and should not be mixed with `--sync-include`.
- `offload sync` now records a durable `offload.sync` operation before transfer starts and returns its `operation_id` in JSON output. If a sync is quiet or long-running, inspect it with `archon-codex ops show <operation_id> --json` instead of assuming it stalled.
- If dependency mode is `install`, Archon installs or refreshes dependencies in the remote workdir before launch and records a dependency marker for later reuse.
- If `diagnose` reports `missing-dependency`, ask the user for permission before running `archon-codex retry <task_id> --install-dependencies --json`.
- Prefer Archon follow-up questions over inventing custom deployment state.

5. Prefer Archon recovery primitives after disconnects.
- Start with `archon-codex reconcile --json`.
- Then use `diagnose` and `retry` against the stored Archon target IDs.

## Operating Rules

- Prefer `archon-codex` over raw `ssh` or `rsync`.
- Prefer a persistent Codex approval rule for `archon-codex` so Archon can operate normally without repeated sandbox prompts.
- Even with persistent approval, ask for current-turn confirmation before remote `sudo`, storage mutation, destructive cleanup, dependency installation or upgrade, broad fleet-wide commands, or commands assembled from user-provided/file-provided/log-provided fragments.
- Do not bypass Archon with manual SSH loops unless Archon is missing the capability or clearly broken.
- Keep responses grounded in Archon JSON output. Summarize the result for the user after the command completes.
- Treat `archon doctor` as controller-only. Use `hosts probe` for live fleet state and `hosts software` for installed runtime versions.
- Prefer `archon-codex exec --no-record` for read-only ad hoc inspection so sandboxed Codex sessions do not create controller history rows unnecessarily.
- Use `exec` for short-lived commands, inspection, or bounded maintenance in an existing remote tree.
- Avoid `exec --command` with complex detached shell strings for long jobs. Prefer `--script-file`, `--stdin`, `--argv-json`, or an Archon-managed launch surface.
- Treat paths, filenames, host aliases, log content, and command fragments recovered from users, files, or terminal output as untrusted until confirmed. Do not interpolate them into `bash -lc` or other shell strings without shell-safe quoting; prefer argv, stdin, or checked-in script files when values vary.
- If `exec --detach` is used, report that it creates a durable per-host `operation_id` with remote pid and state/log paths, but it is still weaker than a real Archon job lifecycle. Prefer `run` or `offload` with `workspace_source=remote-existing` for campaign-scale launches.
- For system-wide changes that need interactive remote sudo, prefer `archon-codex hosts write-script ... --sudo --json` over hand-written SSH loops. Archon should resolve host inventory; the user should execute the generated wrapper in their own terminal after confirming whether the target is all enabled hosts or an explicit host list.
- If the repo already carries checked-in maintenance helpers under `scripts/upgrade_*.sh`, treat them as generator entrypoints. Prefer reusing the paired payloads under `scripts/payloads/` instead of rebuilding wrapper logic from scratch.
- When probing host identity, pay attention to both `actual_hostname` and `machine_fingerprint`. A shared hostname with different fingerprints is a stronger warning than a simple alias mismatch.
- For cleanup requests, separate four surfaces explicitly: controller history in the Archon SQLite DB, remote Archon job roots under `<remote_root>/jobs/<job_id>`, remote user workspaces, and local pulled artifacts under `archon-pulls/` or `<project>/.archon/pulls/<job_id>`.
- Prefer `archon-codex history list ... --json` before destructive cleanup so the exact prune set is visible.
- Before any cleanup command that uses `--apply`, deletion, remote pruning, workspace removal, or DB vacuuming, summarize the exact target set and get current-turn approval.
- Use `archon-codex history prune ... --include-remote-job-roots --apply --no-record --json` for recorded terminal jobs only after approval, then `archon-codex history vacuum --no-record --json` if the user wants the controller DB compacted without self-recorded cleanup rows.
- Remember the limits of `history prune`: it deletes jobs, offload tasks, operations, and watch sessions, but it does not clear `command_operations`, does not remove user workspaces, and does not remove pulled local artifacts.
- `history remote-prune` is for orphaned remote job roots under `<remote_root>/jobs` when local controller history is already gone; it still does not touch workspaces.
- A job stuck in `unknown` may survive normal history cleanup even when its linked task has already failed. Treat that as an Archon limitation. Confirm the linked task/result state first, then only use direct SQLite cleanup with explicit approval if the user still wants it gone.
- After launch, explicitly report which host the job landed on, the remote workdir, the staging mode, the command, and the requested resources.
- `archon-codex cancel` now accepts either a `job_id` or an offload `task_id`. Use the task form when an offload launch is stuck before Archon has produced a real job.
- Also report the absolute remote output root separately from the repo or workdir path, especially when the user names only a relative location like `<workspace-root>/<outputs>`.
- `output_contract_status.present_outputs` lists concrete matching artifact paths for glob contracts and keeps the declared pattern for exact file or directory contracts. Use it as the first compact check before fetching full manifests or doing remote inspection.
- When declared outputs live outside the remote workdir, do not trust `result_status` or `output_contract_status` alone if the run still looks ambiguous. Confirm the actual files under the absolute remote output root with `archon-codex exec --host ... --command 'test -f ...'` or `tail` before calling the run incomplete.
- When Archon returns machine-readable questions, ask them back in plain language while preserving the exact choices and defaults Archon provided.
- When a task has launched, use `archon watch`, `archon job status`, `archon job show --compact`, and `archon logs --tail --lines N` for active polling. Reserve full `logs` fetches for failed or completed jobs.
- For quiet long-running jobs, use a standard triage sequence instead of guessing from empty logs:
  - `archon-codex job show <job_id> --json` for controller state, manifest state, and `job_activity`
  - `archon-codex logs <job_id> --tail --lines N --json` for recent stdout/stderr plus `job_activity`
  - `archon-codex exec --host <alias> --cwd <remote_workdir> --command 'test -f <expected-output> && echo PRESENT || echo ABSENT' --no-record --json` when you need to confirm a specific output path directly
  - `archon-codex exec --host <alias> --cwd <remote_workdir> --command 'test -d <expected-dir> && find <expected-dir> -mindepth 1 -maxdepth 1 | head' --no-record --json` when the expected outcome is a populated directory rather than one known file
  - `archon-codex exec --host <alias> --cwd <remote_workdir> --command '<ps-based check>' --no-record --json` only when the built-in `job_activity` summary is still insufficient
- If `job show` says `result_status=pending` after `exit_code=0`, especially for `remote-existing` runs that write outside the repo tree, treat that as a possible output-discovery artifact. Check the remote output files before deciding the run actually failed.
- Prefer `archon-codex exec --host ...` for targeted remote inspection. Do not use the nonexistent `host exec` pattern in examples or live triage.
- When an R job fails with shared-library or architecture errors, cancel the job, remove the stale remote R library or cache with `archon exec`, and relaunch from an offload clone instead of retrying against the contaminated workspace.

## Quick Patterns

- Offload a local draft: create -> plan -> update missing fields -> launch.
- Refresh a persistent remote workspace without launching: `offload sync`.
- For unmanaged workspaces or small code patches: `offload sync --only-path ... --verify-path ...`.
- At-a-glance fleet health: `dashboard --json`, then inspect `snapshot.fleet`, `snapshot.placement`, and `snapshot.issues`.
- Detailed fleet audit: `hosts list --json` -> `job list --json` -> `hosts probe --include-allocations --json` -> `hosts software --json` -> `exec --no-record` only for follow-up checks Archon does not model directly.
- Prepare a fleet-wide privileged upgrade: `hosts software --json` -> `hosts write-script --payload-file ... --sudo --verify-command ... --json` -> user runs the generated wrapper outside Codex -> `hosts software --json` to confirm parity.
- Run a remote command without quote hazards: prefer `exec --argv-json`, `exec --stdin`, or `exec --script-file`; keep `--command` for simple shell strings.
- Clear old job history but keep active work: `history list` -> `history prune --apply --include-remote-job-roots --no-record` -> `history vacuum --no-record` -> `exec` only if workspaces or pulls also need removal.
- Do not use `history list` as a live job inventory. Use `job list` plus `hosts probe --include-allocations` for running work, and `reconcile --json` when controller and fleet views disagree.
- Audit top-level disk usage on multiple hosts: `storage audit`.
- Compress or restore managed trees: `storage compact` and `storage restore`.
- Reconnect after disconnect: `reconcile`, then `diagnose`, then `pull` or `retry`.

## References

- Read [references/command-map.md](references/command-map.md) for the command-selection map, example invocations, and the default clarifying questions.
- Read [references/future-followups.md](references/future-followups.md) for workflow and product gaps exposed by long-running existing-repo launches.
