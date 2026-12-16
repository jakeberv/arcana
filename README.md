# Arcana

Arcana is a version-controlled collection of authored Codex skills. It keeps reusable operator knowledge in plain skill folders while leaving Codex-managed system, plugin, cache, and local state out of Git.

## Skills

- `archon-operator`: Operate the Archon SSH workstation orchestrator for remote compute, fleet health, storage, and recovery workflows.
- [`interactive-checklist`](interactive-checklist/): Choose proposed edits or track tasks with a clickable checklist. Checking an item records a preference. Ask Codex to proceed when you're ready to apply selected edits.
- `thread-reaper`: Generate paste-ready handoff prompts for continuing saturated or confusing Codex threads in a fresh thread.

## Repository Layout

```text
arcana/
├── AGENTS.md
├── README.md
├── specs/
│   ├── repository-spec.md
│   ├── security-spec.md
│   └── skill-spec.md
├── archon-operator/
│   ├── SKILL.md
│   ├── agents/openai.yaml
│   └── references/
├── interactive-checklist/
│   ├── SKILL.md
│   ├── agents/openai.yaml
│   └── assets/checklist.html
└── thread-reaper/
    ├── SKILL.md
    └── agents/openai.yaml
```

Each top-level skill folder is a Codex skill package. Repo-level docs and specs belong at the root or under `specs/`, not inside individual skill folders.

## Using These Skills

Codex discovers skills from its configured skills directory, normally:

```bash
${CODEX_HOME:-$HOME/.codex}/skills
```

To use a skill from this repo, copy or sync the relevant skill folder into that directory. Keep the copied folder shape unchanged: `SKILL.md` at the skill root, optional `agents/`, and optional `references/`, `scripts/`, or `assets/`.

For example, try `$interactive-checklist Turn these suggestions into a checklist so I can choose which edits to apply.` The skill uses `visualize` for inline checklists and can offer a local HTML file when inline display is unavailable.

## Maintenance

Before committing changes:

1. Check `git status --short`.
2. Validate changed skills with the skill creator validator when available.
3. Run a focused secret/privacy scan before pushing.
4. Keep `.gitignore` whitelist-based so only authored skills and repo docs are tracked.

See `specs/` for the operating rules behind those steps.
