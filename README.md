# badcoders-setup

Compositor for Claude Code. Pulls the best tools, merges them with priority system, installs to `~/.claude/`.

## Quick Start

```bash
git clone https://github.com/legacynik/badcoders-setup.git
cd badcoders-setup
./install.sh
```

## What Gets Installed

### Core (always)
- **claude-bootstrap** (alinaqi/claude-bootstrap) — 46 skills: TDD, security, code review, agents
- **marvin-template** (SterlingChin/marvin-template) — session management, daily briefing
- **Custom overrides** — test-quality-gate, real-testing, pre-push hook

### MCP Servers (always)
- **context7** — up-to-date library docs
- **sequential-thinking** — structured reasoning
- **shadcn** — UI component lookup
- **CodeGraphContext** — code relationship analysis (auto-detected)
- **firecrawl** — web scraping/search (asks for API key)

### Optional (asks step by step)
- 🎯 **Marketing Skills** — 34 skills: copywriting, SEO, CRO + 60 integrations
- 📋 **BMAD Method** — agile PM framework with 35 workflows
- 🔧 **n8n** — debug workflows + MCP servers
- 🤖 **Archon** — AI agent builder framework

## Priority System

```
claude-bootstrap  →  marvin  →  optional packages  →  custom/
(base)              (layer 2)    (layer 3)            (WINS)
```

Last write wins. Your `custom/` overrides always take precedence.

## Commands

```bash
./install.sh              # First install (interactive)
./install.sh --update     # Pull latest from all sources
./install.sh --reset      # Re-choose optional packages
./install.sh --dry-run    # Preview without changes
```

## Customization

Add your own skills, commands, or hooks in `custom/`:

```
custom/
├── skills/           # Your SKILL.md files (override upstream)
├── commands/         # Your slash commands
├── hooks/            # Your git/claude hooks
├── scripts/          # Helper scripts
└── templates/        # CLAUDE.md + PROJECT.md templates
```

## Adding a New Source

Edit `sources.json` and add to `optional`:

```json
{
  "name": "my-tool",
  "repo": "user/repo",
  "emoji": "🔥",
  "description": "What it does"
}
```

Run `./install.sh --reset` to be prompted for the new package.

## Per-Project Setup

After the global install, initialize each project:

```bash
cd ~/my-project
~/badcoders-setup/custom/scripts/setup-project.sh

# Or non-interactive with defaults:
~/badcoders-setup/custom/scripts/setup-project.sh --defaults
```

This creates in your project:

```
my-project/
├── CLAUDE.md                    # Dev rules (TDD, quality gate, code style)
├── PROJECT.md                   # Project context (stack, commands, dirs)
├── _project_specs/
│   ├── sprint-status.yaml       # Sprint tracking
│   └── decisions.md             # Decision log
├── state/
│   ├── goals.md                 # Project goals
│   ├── current.md               # Current priorities
│   └── todos.md                 # Persistent task list
└── sessions/                    # Session logs (/start, /end)
```

## Two-Step Setup (TL;DR)

```bash
# Step 1: Global install (once)
cd ~/badcoders-setup && ./install.sh

# Step 2: Per-project init (each project)
cd ~/my-project && ~/badcoders-setup/custom/scripts/setup-project.sh
```

## Templates

Two templates are used during per-project setup:

- **CLAUDE.md** — Development rules (TDD, testing quality gate, pre-commit, code style). Same for every project.
- **PROJECT.md** — Project-specific context (stack, commands, directories, env vars). Customized per project.
