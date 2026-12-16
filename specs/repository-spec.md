# Repository Spec

## Purpose

Arcana is the version-controlled home for authored Codex skills. The repo should remain portable, private-safe, and easy to sync into a live Codex skills directory.

## Tracking Model

The repository uses a whitelist `.gitignore`:

- ignore everything by default
- unignore repo-level docs and specs
- unignore only authored skill folders
- re-ignore local metadata, credentials, logs, caches, databases, archives, and scratch artifacts

Do not track Codex-managed `.system` skills or plugin-provided skills.

## Skill Placement

Top-level folders containing `SKILL.md` are skill packages. Repo-level project docs belong outside those folders.

Allowed top-level content:

- `.gitignore`
- `README.md`
- `AGENTS.md`
- `specs/`
- authored skill folders

Avoid adding root-level build systems or package managers unless a real shared tool is needed.

## Live Use

Keep each skill folder intact when copying or syncing it. Follow the [installation instructions](../README.md#using-these-skills) for personal and project locations. When a checkout doubles as a live skills directory, review only the files intended for publication. Local skills can share that directory and remain ignored.

Do not require symlinks for normal operation. If symlinks are used locally, document that as a machine-local choice and do not make the repo depend on it.

## Commit Hygiene

Each commit should keep a coherent scope:

- one skill behavior update
- one documentation/spec update
- one security hardening pass
- one repo maintenance change

Run checks before pushing and note any validator limitations.
