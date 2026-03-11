# badcoders-setup

Opinionated Claude Code starter kit. Combines three tools into one setup:

- **[claude-bootstrap](https://github.com/alinaqi/claude-bootstrap)** — 46+ skills, commands, hooks
- **[marvin-template](https://github.com/SterlingChin/marvin-template)** — AI Chief of Staff, session management, goals
- **[BMAD-METHOD](https://github.com/bmad-code-org/BMAD-METHOD)** — Agile PM framework (optional, via npm)

## Quick Start

```bash
# 1. Clone
git clone https://github.com/legacynik/badcoders-setup.git
cd badcoders-setup

# 2. Install globally (skills, commands, hooks → ~/.claude/)
./install.sh

# 3. Init a new project
cd ~/your-project
/path/to/badcoders-setup/setup-project.sh
```

## How It Works

```
badcoders-setup/
├── upstream/                    # Auto-updated from source repos
│   ├── claude-bootstrap/        # 46+ skills, commands, hooks
│   └── marvin-template/         # Session mgmt, goals, integrations
├── custom/                      # YOUR overrides (always win)
│   ├── commands/                # start, end, update, help
│   ├── skills/                  # Add your SKILL.md files here
│   └── templates/CLAUDE.md      # Project template
├── install.sh                   # Global install → ~/.claude/
├── setup-project.sh             # Per-project init
└── update.sh                    # Pull upstream updates
```

**Priority:** `custom/` > `upstream/marvin-template` > `upstream/claude-bootstrap`

Custom always wins. Upstream updates never overwrite your customizations.

## Scripts

| Script | What | When |
|--------|------|------|
| `./install.sh` | Install skills/commands globally | Once, or after updates |
| `./setup-project.sh` | Init a project (CLAUDE.md, state/, session/) | Once per project |
| `./update.sh` | Pull latest from upstream repos | When you want updates |
| `./update.sh --check` | Preview available updates | Anytime |

## Per-Project Structure

After running `setup-project.sh` in a project:

```
your-project/
├── CLAUDE.md                    # Source of truth
├── state/                       # Goals, priorities, todos
├── _project_specs/session/      # Session logs, decisions, archives
├── reports/                     # Weekly reports
└── .claude/settings.local.json  # Local settings
```

## Adding Custom Skills

```bash
# Add a SKILL.md to custom/skills/
mkdir -p custom/skills/my-skill
# paste content into custom/skills/my-skill/SKILL.md

# Re-run install
./install.sh
```

## Updating

```bash
# Check for updates
./update.sh --check

# Pull updates
./update.sh
```

Uses git subtrees — upstream changes merge cleanly, your `custom/` overrides are never touched.

## Commands

| Command | What |
|---------|------|
| `/start` | Session briefing + workflow recommendations |
| `/end` | Save state, log decisions, offer commit |
| `/update` | Quick checkpoint mid-session |
| `/help` | Show all available commands |
| `/commit` | Review and commit changes |
| `/report` | Weekly summary |

## Credits

Built on top of:
- [claude-bootstrap](https://github.com/alinaqi/claude-bootstrap) by Ali Naqi
- [marvin-template](https://github.com/SterlingChin/marvin-template) by Sterling Chin
- [BMAD-METHOD](https://github.com/bmad-code-org/BMAD-METHOD) by bmad-code-org
