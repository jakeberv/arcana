# Skill Spec

## Required Shape

Each skill folder must contain:

```text
skill-name/
└── SKILL.md
```

Recommended optional metadata:

```text
skill-name/
└── agents/openai.yaml
```

Optional resources:

```text
skill-name/
├── references/
├── scripts/
└── assets/
```

## SKILL.md

`SKILL.md` must start with YAML frontmatter containing only:

```yaml
---
name: skill-name
description: Clear trigger and capability description.
---
```

The body should tell another Codex instance how to use the skill. Keep it concise, imperative, and focused on non-obvious procedural knowledge.

## References

Use `references/` for detailed domain notes, command maps, schemas, or examples that are only needed sometimes. Link each reference directly from `SKILL.md` and state when to read it.

## Scripts And Assets

Use `scripts/` for deterministic repeated operations. Use `assets/` for templates or files consumed by outputs.

Do not store secrets, local credentials, private logs, generated outputs, or bulky archives in a skill folder.

## Prohibited Inside Skill Folders

Do not add:

- `README.md`
- changelogs
- install guides
- repo process docs
- scratch notes

Those belong at the repo level, if they belong anywhere.
