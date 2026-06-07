# Security Spec

## Privacy Baseline

Skills should avoid publishing local identity or infrastructure details unless they are essential to the skill's function.

Prefer placeholders:

- `<host-alias>`
- `<remote-user>`
- `<workspace-root>`
- `<project>`
- `<job_id>`
- `<task_id>`

Avoid hardcoded personal paths, emails, usernames, hostnames, project names, private repo paths, and production-like secrets.

## Secret Handling

Never commit:

- API keys or tokens
- private keys or certificates
- `.env`, `.netrc`, `.npmrc`, `.pypirc`, or credential files
- SQLite databases or app state
- logs containing command output or remote state

The whitelist `.gitignore` should remain conservative.

## Operational Guardrails

Skills that instruct Codex to operate external systems must preserve explicit confirmation gates for:

- remote `sudo`
- destructive cleanup
- storage mutation
- dependency installation or upgrade
- broad fleet-wide commands
- shell commands assembled from user-provided, file-provided, or log-provided fragments

Prefer structured arguments, stdin, or script files over interpolated shell strings.

## Pre-Push Review

Before pushing:

```bash
git status --short
git diff --check
git diff --cached --check
rg -n --hidden --glob '!**/.DS_Store' '(BEGIN .*PRIVATE KEY|OPENSSH PRIVATE KEY|Bearer[[:space:]]+|password[[:space:]]*[:=]|token[[:space:]]*[:=]|api[_-]?key[[:space:]]*[:=])' .
```

Also scan for known local identifiers before publishing to a wider audience.
