# badcoders-setup

Opinionated Claude Code starter kit that combines three powerful tools into one unified setup:

- **[claude-bootstrap](https://github.com/alinaqi/claude-bootstrap)** — 46+ skills, commands, hooks for development
- **[marvin-template](https://github.com/SterlingChin/marvin-template)** — AI Chief of Staff with session management, goal tracking
- **[BMAD-METHOD](https://github.com/bmad-code-org/BMAD-METHOD)** — Agile PM framework (optional, via npm)

---

## Why?

Each of these repos is great on its own, but they overlap in some areas (session management, folder structure, commands) and complement each other in others. This repo:

- **Merges** overlapping features into unified commands (`/start`, `/end`, `/update`)
- **Combines** 46+ dev skills (bootstrap) with goal tracking and session management (marvin)
- **Keeps everything updated** — upstream changes flow in automatically via GitHub Actions
- **Lets you customize** without losing updates — your overrides always win

---

## How It Works

### Architecture

```
badcoders-setup/                 # This repo - you clone it ONCE
├── upstream/                    # Upstream source repos (git subtrees)
│   ├── claude-bootstrap/        #   46+ skills, commands, hooks
│   └── marvin-template/         #   Session mgmt, goals, integrations
├── custom/                      # YOUR overrides (always win over upstream)
│   ├── commands/                #   Merged: start, end, update, help
│   ├── skills/                  #   Your custom SKILL.md files
│   └── templates/CLAUDE.md      #   Template for new projects
├── .claude/agents/              # Agent definitions for /spawn-team
├── install.sh                   # Installs everything to ~/.claude/
├── setup-project.sh             # Initializes a new project
└── update.sh                    # Pulls updates from upstream repos
```

### Priority System

When the same skill or command exists in multiple places:

```
custom/          ← WINS (your overrides)
  ↑ overwrites
upstream/marvin-template
  ↑ overwrites
upstream/claude-bootstrap  ← BASE
```

**Your customizations are never lost.** Upstream updates only affect files you haven't overridden.

---

## Quick Start

### 1. Clone this repo

```bash
git clone https://github.com/legacynik/badcoders-setup.git
cd badcoders-setup
```

### 2. Install globally

```bash
./install.sh
```

This copies skills, commands, and hooks to `~/.claude/`, making them available in **all** your projects. You only run this once (and again after updates).

### 3. Initialize a project

```bash
cd ~/my-project
/path/to/badcoders-setup/setup-project.sh
```

The setup wizard asks for:
- Project name
- Tech stack (Next.js, FastAPI, Flutter, React+Node, Python, General)
- Claude personality (Professional, Casual, Sarcastic)
- Optional: BMAD method, n8n integration, other integrations

Or skip the wizard:

```bash
/path/to/badcoders-setup/setup-project.sh --defaults
```

### 4. Start working

```bash
cd ~/my-project
claude
> /start
```

---

## Multi-Project Workflow

This setup is designed for managing multiple projects. Each project is independent:

```
~/Projects/
├── project-a/          ← cd here + claude → context A
│   ├── CLAUDE.md       ← rules for project A
│   ├── state/          ← goals/priorities for A
│   └── _project_specs/ ← sessions for A
├── project-b/          ← cd here + claude → context B
│   ├── CLAUDE.md
│   └── ...
└── project-c/
```

**How it works:**
- `install.sh` runs **once** — installs skills/commands globally
- `setup-project.sh` runs **per project** — creates project-specific files
- When you `cd project-a && claude`, Claude reads project-a's `CLAUDE.md`
- `/start` in project-a only knows about project-a
- Skills and commands are shared across all projects via `~/.claude/`

**No hub needed.** Claude Code's memory system (`~/.claude/projects/`) already persists context across sessions per project.

---

## What Gets Created Per Project

After running `setup-project.sh` in a project:

```
your-project/
├── CLAUDE.md                         # Source of truth (never overwritten by updates)
├── state/                            # Project-level state
│   ├── goals.md                      #   Objectives and milestones
│   ├── current.md                    #   Active priorities and threads
│   └── todos.md                      #   Persistent task list
├── reports/                          # Weekly reports (from /report)
├── _project_specs/                   # Project specifications
│   ├── sprint-status.yaml            #   Sprint tracking
│   └── session/                      #   Session management
│       ├── current-state.md          #     Active work state
│       ├── decisions.md              #     Decision log
│       ├── daily/                    #     Daily session logs
│       ├── weekly/                   #     Weekly summaries
│       └── archive/                  #     Completed session archives
└── .claude/settings.local.json       # Project-local Claude settings
```

### File Responsibilities

| File | What it tracks | Updated by |
|------|---------------|------------|
| `CLAUDE.md` | Rules, personality, tech stack | You (rarely) |
| `state/goals.md` | Project objectives | You, /end |
| `state/current.md` | What you're working on | /end, /update |
| `state/todos.md` | Task list across sessions | /start, /end |
| `session/current-state.md` | How the work is going (active task, phase) | /update, /end |
| `session/decisions.md` | Architectural decisions | /end |
| `session/daily/{date}.md` | Today's session log | /start, /end |

---

## Commands

### Session Commands

| Command | What it does |
|---------|-------------|
| `/start` | Read goals, priorities, yesterday's log. Give briefing. Detect task type and recommend skills |
| `/end` | Summarize session, update state files, log decisions, offer git commit |
| `/update` | Quick checkpoint: save progress mid-session (3 tiers: quick/full/archive) |
| `/help` | Show all available commands organized by category |

### Development Commands

| Command | What it does |
|---------|-------------|
| `/commit` | Review and commit git changes |
| `/report` | Generate weekly summary |
| `/code` | Open in IDE |
| `/spawn-team` | Spawn parallel agent team for feature implementation |
| `/initialize-project` | Bootstrap a new project with skills |
| `/analyze-repo` | Analyze repository structure and patterns |

### BMAD Commands (if installed)

| Command | What it does |
|---------|-------------|
| `/bmad-help` | Show all BMAD commands |
| `/bmad-brainstorming` | Guided brainstorming session |
| `/bmad-bmm-create-prd` | Create Product Requirements Document |
| `/bmad-bmm-sprint-planning` | Sprint planning |
| `/bmad-bmm-dev-story` | Execute a user story |

Run `/bmad-help` for the full list.

---

## Adding Custom Skills

### From skills.sh or your own

```bash
# Create skill folder
mkdir -p custom/skills/my-skill

# Add your SKILL.md
cat > custom/skills/my-skill/SKILL.md << 'EOF'
---
name: my-skill
description: What this skill does
---

# My Skill

Instructions here...
EOF

# Re-install to activate
./install.sh
```

### Override an upstream skill

To customize a skill from bootstrap or marvin, create the same name in `custom/skills/`:

```bash
# This will override the bootstrap "base" skill
mkdir -p custom/skills/base
cp upstream/claude-bootstrap/skills/base/SKILL.md custom/skills/base/SKILL.md
# Edit custom/skills/base/SKILL.md with your changes
```

### Other types of extensions

| Type | How to add | Goes in badcoders-setup? |
|------|-----------|------------------------|
| SKILL.md skills | `custom/skills/name/SKILL.md` + `./install.sh` | Yes |
| Inference.sh tools | `claude /plugin install inference-sh` | No (plugin) |
| MCP servers | `claude mcp add name` | No (per-project) |
| BMAD method | `npx bmad-method install` (in project) | No (npm) |

---

## Staying Updated

### Automatic (GitHub Action)

A weekly GitHub Action checks for upstream updates every Monday. If updates are available:
- **Clean merge** → Opens a PR automatically
- **Conflict** → Opens an issue telling you to run `./update.sh` locally

You can also trigger it manually: GitHub → Actions tab → "Check Upstream Updates" → Run workflow.

### Manual

```bash
# Preview available updates
./update.sh --check

# Pull updates (interactive, asks confirmation)
./update.sh

# After updating, re-install
./install.sh
```

### What's safe?

| What | Touched by updates? |
|------|-------------------|
| `upstream/` | Yes (that's the point) |
| `~/.claude/skills/` | Yes (re-installed by `./install.sh`) |
| `custom/` | **Never** |
| Project `CLAUDE.md` | **Never** |
| Project `state/`, `_project_specs/` | **Never** |
| `.env` files | **Never** |

**Rule:** Never edit files in `~/.claude/` directly. Always edit in `custom/` — otherwise your changes are lost on next `./install.sh`.

---

## Credits

Built on top of:
- [claude-bootstrap](https://github.com/alinaqi/claude-bootstrap) by Ali Naqi
- [marvin-template](https://github.com/SterlingChin/marvin-template) by Sterling Chin
- [BMAD-METHOD](https://github.com/bmad-code-org/BMAD-METHOD) by bmad-code-org
