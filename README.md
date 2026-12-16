# Arcana

[![Arcana checks](https://github.com/jakeberv/arcana/actions/workflows/checks.yml/badge.svg?branch=main)](https://github.com/jakeberv/arcana/actions/workflows/checks.yml)

Arcana is a collection of independent Codex skills. **Pick one skill and paste its install prompt into Codex.** You can use it without maintaining a Git checkout.

Arcana is available under the [PolyForm Noncommercial License 1.0.0](LICENSE). See [licensing and commercial inquiries](#license) before redistributing a skill or using it commercially.

## Available skills

### [Interactive Checklist](interactive-checklist/)

Choose proposed edits or track tasks with a clickable checklist. Checking a box records a choice. Ask Codex to proceed when you're ready to apply selected edits.

```text
$skill-installer Install https://github.com/jakeberv/arcana/tree/main/interactive-checklist
```

Try `$interactive-checklist Turn these suggestions into a checklist so I can choose which edits to apply.`

### [Thread Reaper](thread-reaper/)

Carry decisions, open questions, and next steps into a fresh conversation. Get a paste-ready prompt or ask Codex to start a new thread.

```text
$skill-installer Install https://github.com/jakeberv/arcana/tree/main/thread-reaper
```

Try `$thread-reaper Write a handoff prompt with the decisions we made, remaining work, and checks to run.`

### [Archon Operator](archon-operator/)

Choose hosts, offload compute jobs, check fleet health, and manage storage and recovery through Archon.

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

| Skill | Requirements |
| --- | --- |
| Interactive Checklist | Inline display uses `visualize`. Otherwise open the local HTML checklist and report selected numbers in chat. |
| Thread Reaper | Starting a thread requires thread-management tools in the current Codex session. A paste-ready handoff works without them. |
| Archon Operator | Configure Archon and SSH access to the target hosts separately. The skill prefers the `archon-codex` wrapper. |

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

For commercial use outside those permissions, contact the [repository owner](https://github.com/jakeberv) for prior written permission.

If you share even one skill, include the [license text](LICENSE) or the [official license URL](https://polyformproject.org/licenses/noncommercial/1.0.0) and pass along any required notices.
