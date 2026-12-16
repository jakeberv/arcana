# Arcana

[![Arcana checks](https://github.com/jakeberv/arcana/actions/workflows/checks.yml/badge.svg?branch=main)](https://github.com/jakeberv/arcana/actions/workflows/checks.yml)
[![License: PolyForm Noncommercial 1.0.0](https://img.shields.io/badge/license-PolyForm%20Noncommercial%201.0.0-blue)](LICENSE)
[![3 skills](https://img.shields.io/badge/skills-3-teal)](#available-skills)

Arcana is a collection of independent Codex skills. **Pick one skill and paste its install prompt into Codex.** You can use it without maintaining a Git checkout.

Arcana is independently maintained and unaffiliated with OpenAI. See [licensing and commercial inquiries](#license) before redistributing a skill or using it commercially.

## Available skills

### [Interactive Checklist](interactive-checklist/)

Choose proposed edits or track tasks with a clickable checklist. Checking a box records a choice. Ask Codex to proceed when you're ready to apply selected edits.

**Before installing** — Inline checklists need OpenAI Visualize and a host that renders them. In the [Codex CLI or IDE extension](https://learn.chatgpt.com/docs/visualizations), use a local HTML file in a browser and send the selected numbers back in chat.

```text
$skill-installer Install https://github.com/jakeberv/arcana/tree/main/interactive-checklist
```

Try `$interactive-checklist Turn these suggestions into a checklist so I can choose which edits to apply.`

### [Thread Reaper](thread-reaper/)

Carry decisions, open questions, and next steps into a fresh conversation. Get a paste-ready prompt or ask Codex to start a new thread.

**Before installing** — No external software is needed. The skill uses the context available in the current conversation. Starting a new thread requires Codex thread-management tools in that session.

```text
$skill-installer Install https://github.com/jakeberv/arcana/tree/main/thread-reaper
```

Try `$thread-reaper Write a handoff prompt with the decisions we made, remaining work, and checks to run.`

### [Archon Operator](archon-operator/)

Choose hosts, offload compute jobs, check fleet health, and manage storage and recovery through Archon.

**Before installing** — Install Archon separately. Remote operations require configured hosts and SSH access. The `archon-codex` wrapper is optional.

```text
$skill-installer Install https://github.com/jakeberv/arcana/tree/main/archon-operator
```

Try `$archon-operator Check capacity on <host-alias> for this job. Show me a plan and wait before launching it.`

## Using These Skills

### Install an individual skill (recommended)

Use one of the prompts above. The installer defaults to `${CODEX_HOME:-$HOME/.codex}/skills` and stops if the destination already exists. Check for existing installations first. Duplicate names can appear more than once in the skill picker.

For manual installation, copy the whole skill folder into a **new** directory such as `~/.agents/skills/thread-reaper/` or `.agents/skills/thread-reaper/` at a project root. Keep `SKILL.md` directly inside that folder. See [Codex skill locations](https://learn.chatgpt.com/docs/build-skills#where-codex-loads-local-skills).

On the next turn, use `/skills` or type `$` in the Codex CLI or IDE extension to check discovery. In ChatGPT, type `@` to select an available skill.

### Install the entire collection

To install all three skills without managing Git, paste this into Codex.

```text
$skill-installer Install interactive-checklist, thread-reaper, and archon-operator from https://github.com/jakeberv/arcana on main. Check all three destinations first. Skip already installed skills and report which ones you skipped.
```

### Use an existing skills directory as a checkout (advanced)

For maintainers who want to edit the same files Codex loads, the skills directory itself can be the Arcana checkout. Choose this **instead of** installing individual copies. The default-deny [ignore rules](.gitignore) keep unrelated local skills out of normal Git staging.

The example below requires Git and Python 3 on macOS or Linux. Set `dest` to the skills directory your Codex installation uses. Pause other writes to that directory during setup. The script clones separately and checks every top-level name, including hidden files and broken symlinks. **Any collision stops setup before copying.** If you already have a checkout, use the update instructions below.

```bash
python3 - <<'PYTHON'
import os, shutil, subprocess, tempfile
from pathlib import Path

dest = Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex") / "skills"
if dest.is_symlink() or (dest.exists() and not dest.is_dir()):
    raise SystemExit(f"Expected a regular directory at {dest}")
dest.mkdir(parents=True, exist_ok=True)
if subprocess.run(["git", "-C", str(dest), "rev-parse", "--git-dir"],
                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0:
    raise SystemExit("Already inside a Git repository. Stopping.")

with tempfile.TemporaryDirectory() as tmp:
    source = Path(tmp) / "arcana"
    subprocess.run(["git", "clone", "--branch", "main",
                    "https://github.com/jakeberv/arcana.git", str(source)], check=True)
    entries = sorted(source.iterdir(), key=lambda p: p.name == ".git")
    conflicts = [p.name for p in entries if os.path.lexists(dest / p.name)]
    if conflicts:
        raise SystemExit("Existing names, nothing copied: " + ", ".join(conflicts))

    backup = Path(tempfile.mkdtemp(prefix="skills-backup-", dir=dest.parent)) / "skills"
    print("Backup:", backup)
    shutil.copytree(dest, backup, symlinks=True)
    for item in entries:
        target = dest / item.name
        if item.is_dir():
            shutil.copytree(item, target, symlinks=True)
        else:
            with item.open("rb") as src, target.open("xb") as dst:
                shutil.copyfileobj(src, dst)
subprocess.run(["git", "-C", str(dest), "status", "--short", "--branch"], check=True)
PYTHON
```

Keep the backup private. If copying fails or you need to roll back, pause Codex, rename the current skills directory to an unused name, and copy the backup back to the original location. Compare any later edits before discarding either copy. Avoid `git clean` and force checkouts in a live skills directory.

## Updating skills

- **Individual or collection installs** are snapshots. Ask Codex to download the latest version to a temporary folder, compare it with your installed copy, and show changes before applying them. Back up local edits first.
- **Live checkout** users can run the following from the skills directory to preview incoming changes.

```bash
git status --short --branch
git fetch origin
git diff --name-status HEAD origin/main
```

On a clean `main` branch, check incoming paths against private files too. Git status normally hides ignored files. If anything overlaps, stop and reconcile it separately. Otherwise run `git merge --ff-only --no-overwrite-ignore origin/main`. For contributions, work on a branch, stage only intended paths, and follow [AGENTS.md](AGENTS.md).

## Compatibility and dependencies

Installing a skill adds its instructions and resources. It does not install external software or enable host features.

| Skill | Required | Optional capability | Fallback |
| --- | --- | --- | --- |
| Interactive Checklist | Ability to create HTML files | `visualize` and inline rendering | Open the file in a JavaScript-enabled browser. Selections stay local until you report their numbers in chat. |
| Thread Reaper | Conversation context or supplied notes | Codex thread creation | Paste the generated handoff into a new conversation. |
| Archon Operator | Archon CLI, plus configured hosts and SSH access for remote work | `archon-codex` wrapper | Use the underlying `archon` command with `ARCHON_TRANSPORT_PROFILE=codex`. |

## Repository Layout

```text
arcana/
├── .github/
│   ├── check.rb
│   └── workflows/checks.yml
├── .gitignore
├── AGENTS.md
├── LICENSE
├── README.md
├── archon-operator/
│   ├── LICENSE.txt
│   ├── SKILL.md
│   ├── agents/openai.yaml
│   └── references/
├── interactive-checklist/
│   ├── LICENSE.txt
│   ├── SKILL.md
│   ├── agents/openai.yaml
│   └── assets/checklist.html
└── thread-reaper/
    ├── LICENSE.txt
    ├── SKILL.md
    └── agents/openai.yaml
```

## Contributing

Bug reports and focused pull requests are welcome. For a new skill or a major behavior change, [open an issue](https://github.com/jakeberv/arcana/issues/new) first to discuss the use case. In a pull request, describe what changed and how you tested it.

Submit only material you have the right to share. By submitting a contribution, you agree to license it under the [PolyForm Noncommercial License 1.0.0](LICENSE).

## Maintenance and security

Before contributing, copy your GitHub noreply address from [GitHub email settings](https://github.com/settings/emails). Set it for this checkout with `git config --local user.email "<your-github-noreply-address>"`. Both author and committer must use GitHub noreply addresses. Changing this setting affects future commits only.

[GitHub Actions](.github/workflows/checks.yml) checks pushes and pull requests. The Ruby check validates skill packages and scans staged files for ignored paths, common credential patterns and personal paths. It also checks author and committer addresses across all fetched refs. [Gitleaks](https://github.com/gitleaks/gitleaks) scans Git history for secrets, including changes that were later deleted.

Use a full checkout. Run the Ruby check after staging, then run both commands after committing and before pushing. CI can flag a disclosure only after upload.

```bash
ruby .github/check.rb
gitleaks git --redact --ignore-gitleaks-allow --log-opts="--all --full-history" .
```

See [AGENTS.md](AGENTS.md) for repository rules and skill package conventions. Before committing, [validate changed skills](AGENTS.md#validation) and [review staged files for sensitive information](AGENTS.md#pre-push-review).

## License

The [PolyForm Noncommercial License 1.0.0](LICENSE) covers Arcana’s skills, templates, documentation, and validation code. It permits noncommercial use and expressly allows use by certain organizations, including educational institutions and public research organizations, regardless of funding source.

For commercial use outside those permissions, request written permission from the [repository owner](https://github.com/jakeberv) before proceeding. [Open a licensing inquiry](https://github.com/jakeberv/arcana/issues/new?title=Commercial%20licensing%20inquiry) with the skill name and a brief description of the proposed use. Keep confidential details out of the issue.

Each skill includes a `LICENSE.txt` with the [official license URL](https://polyformproject.org/licenses/noncommercial/1.0.0). When sharing a skill, keep that file with it or include the [full license](LICENSE). Pass along any required notices.
