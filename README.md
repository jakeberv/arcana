# Arcana

Arcana collects reusable Codex skills for managing remote compute, reviewing proposed edits, and handing work off to a fresh conversation.

## Skills

| Skill | What it does | What it needs |
| --- | --- | --- |
| [`archon-operator`](archon-operator/) | Choose hosts, offload jobs, check fleet health, and manage storage and recovery. | A configured Archon installation and SSH access to the target hosts. The skill prefers the `archon-codex` wrapper. |
| [`interactive-checklist`](interactive-checklist/) | Choose edits or track tasks with a clickable checklist. | Inline checklists use `visualize`. Without inline display, open a local HTML checklist and report your selected numbers in chat. |
| [`thread-reaper`](thread-reaper/) | Prepare a paste-ready handoff or start a fresh Codex thread when you request one. | Creating a thread requires thread-management tools in the current session. The handoff prompt works without them. |

## Using These Skills

Copy or sync the entire folder for each skill you want into one of the [Codex skill locations](https://learn.chatgpt.com/docs/build-skills#where-codex-loads-local-skills).

- For all your projects, use `$HOME/.agents/skills/`.
- For one project, use `.agents/skills/` at its repository root.

For example, a personal installation of Thread Reaper should contain `$HOME/.agents/skills/thread-reaper/SKILL.md` alongside its `agents/` directory. If Codex already discovers your skills under `${CODEX_HOME:-$HOME/.codex}/skills`, you can keep that setup. Installing a second copy can produce duplicate entries.

In the Codex CLI or IDE extension, run `/skills` to check discovery or type `$` to select a skill. In ChatGPT, type `@` to select an available skill.

### Example prompts

- `$archon-operator Check capacity on <host-alias> for this job. Show me a plan and wait before launching it.`
- `$interactive-checklist Turn these suggestions into a checklist so I can choose which edits to apply.`
- `$thread-reaper Write a handoff prompt for a fresh thread. Include the decisions we made, remaining work, and checks to run.`

In Interactive Checklist, checking a box records a choice. Ask Codex to apply your selections when you're ready.

## Repository Layout

```text
arcana/
├── .gitignore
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

## Maintenance

1. Review `git status --short` and keep the [allowlist](.gitignore) limited to authored skills and repository files.
2. Validate each changed skill using the [repository instructions](AGENTS.md).
3. Run the [pre-push checks](specs/security-spec.md#pre-push-review) on the staged files before committing.

See the [repository spec](specs/repository-spec.md) for tracking rules and the [skill spec](specs/skill-spec.md) for package structure.
