# badcoders-setup — Compositor Redesign

## Problem

The current setup embeds upstream repos as git subtrees. This means:
- The repo is bloated with 2000+ upstream files
- Updates require `git subtree pull` which creates merge conflicts
- Diffs are polluted with upstream code changes
- Adding a new source is complex

## Solution

Rewrite `badcoders-setup` as a **compositor** — a lightweight orchestrator that pulls upstream repos at install time, merges them with a priority system, and installs the result to `~/.claude/`.

The repo only contains YOUR code. Everything else is pulled fresh.

## Architecture

```
badcoders-setup/                     # ~30 files, ONLY your stuff
├── install.sh                       # Orchestrator script
├── sources.json                     # Upstream registry (core + optional)
├── custom/                          # YOUR overrides (always win)
│   ├── skills/
│   │   ├── test-quality-gate/SKILL.md   # NEW: mutation + property-based testing
│   │   ├── real-testing/SKILL.md        # From claude-devkit
│   │   └── code-documentation/SKILL.md  # From claude-devkit
│   ├── commands/
│   │   ├── start.md                     # Merged session start
│   │   ├── end.md                       # Merged session end
│   │   ├── update.md                    # Mid-session checkpoint
│   │   └── help.md                      # Available commands
│   ├── hooks/
│   │   └── pre-push                     # Code review gate from devkit
│   ├── scripts/
│   │   └── setup-project.sh             # Per-project initializer
│   └── templates/
│       └── CLAUDE.md                    # Template for new projects
├── .choices                             # Remembers optional selections
└── README.md
```

## sources.json

```json
{
  "core": [
    {
      "name": "claude-bootstrap",
      "repo": "alinaqi/claude-bootstrap",
      "description": "46 skills: TDD, security, code review, agents, databases",
      "install": {
        "skills": "skills/*/",
        "commands": "commands/*.md",
        "hooks": "hooks/*"
      }
    },
    {
      "name": "marvin-template",
      "repo": "SterlingChin/marvin-template",
      "description": "Session management, daily briefing, goal tracking",
      "install": {
        "skills_flat": ".claude/skills/*.md",
        "skills_folder": "skills/*/SKILL.md"
      }
    }
  ],
  "optional": [
    {
      "name": "marketing-skills",
      "repo": "coreyhaines31/marketingskills",
      "emoji": "🎯",
      "description": "34 skills: copywriting, SEO, CRO, paid-ads, analytics + 60 tool integrations",
      "install": {
        "skills": "skills/*/",
        "extras": "_marketing-tools/"
      }
    },
    {
      "name": "n8n",
      "type": "local",
      "path": "custom/integrations/n8n",
      "emoji": "🔧",
      "description": "Debug workflows, sync, dev manager scripts"
    },
    {
      "name": "bmad",
      "type": "npm",
      "package": "bmad-method",
      "emoji": "📋",
      "description": "Agile PM: *pm, *architect, *dev, *qa agents + 35 workflows"
    },
    {
      "name": "archon",
      "repo": "coleam00/Archon",
      "emoji": "🤖",
      "description": "AI agent builder framework with knowledge management"
    }
  ]
}
```

## Install Flow

### Step 1: Core (automatic, no questions)

```
================================================================
  badcoders-setup — Compositor Install
================================================================

Installing core sources...

  Pulling claude-bootstrap (alinaqi/claude-bootstrap)...
  ✓ 46 skills, 4 commands, 2 hooks

  Pulling marvin-template (SterlingChin/marvin-template)...
  ✓ 5 skills, 0 commands

  Applying custom overrides...
  ✓ 3 skills, 4 commands, 1 hook
```

### Step 2: Optional (interactive, one by one)

```
Optional packages:

  🎯 Marketing Skills (coreyhaines31/marketingskills) — 15k★
     34 skills: copywriting, SEO, CRO, paid-ads, analytics + 60 tool integrations
     Install? (y/N): _

  🔧 n8n Integration
     Debug workflows, sync, dev manager scripts
     Install? (y/N): _

  📋 BMAD Method
     Agile PM: *pm, *architect, *dev, *qa agents + 35 workflows
     Install? (y/N): _

  🤖 Archon (coleam00/Archon) — 13.7k★
     AI agent builder framework with knowledge management
     Install? (y/N): _
```

### Step 3: Summary

```
================================================================
  Installation Complete!
================================================================

  Skills:    82 installed
  Commands:  8 installed
  Hooks:     3 installed
  Custom:    3 overrides applied

  Choices saved to .choices (reused on next install)
  Files installed to: ~/.claude/

  Run ./install.sh --update to pull latest from all sources
  Run ./install.sh --reset to re-choose optional packages
================================================================
```

## Priority System

When the same skill/command exists in multiple sources, higher priority wins:

```
claude-bootstrap   → base layer (priority 1)
marvin-template    → overwrites bootstrap where overlap (priority 2)
marketing-skills   → overwrites where overlap (priority 3)
custom/            → ALWAYS wins (priority ∞)
```

Install order = priority order. Last write wins. Custom is always last.

## install.sh Logic

```bash
#!/usr/bin/env bash
set -euo pipefail

CACHE_DIR="$HOME/.cache/badcoders-setup"
CLAUDE_DIR="$HOME/.claude"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHOICES_FILE="$SCRIPT_DIR/.choices"

# 1. Parse args (--update, --reset, --dry-run, --no-interactive)
# 2. Read sources.json
# 3. For each core source:
#    a. Clone or pull into $CACHE_DIR/<name>/
#    b. Copy skills, commands, hooks to $CLAUDE_DIR/
# 4. For each optional source:
#    a. Check .choices file (skip prompt if already answered)
#    b. Ask user if not in .choices
#    c. If yes: clone/pull and install
#    d. Save choice to .choices
# 5. Apply custom/ overrides (always last, always wins)
# 6. Print summary
```

### Key behaviors

- **`--update`**: Skip prompts, pull latest for already-chosen packages
- **`--reset`**: Delete .choices, re-ask everything
- **`--dry-run`**: Show what would happen without copying
- **`--no-interactive`**: Install everything (CI/automation)
- **`.choices`**: Simple key=value file that remembers selections

```
# .choices (auto-generated)
marketing-skills=yes
n8n=no
bmad=yes
archon=no
```

## test-quality-gate Skill

New skill in `custom/skills/test-quality-gate/SKILL.md`:

```markdown
---
name: test-quality-gate
description: >
  Validates test quality after TDD green phase. Use after every test suite
  is written. Enforces mutation testing, property-based testing, boundary
  analysis, and anti-mirror checks. Integrates with superpowers:tdd —
  runs automatically after GREEN, before considering tests complete.
---

# Test Quality Gate

## When This Runs

After every GREEN phase in TDD. The cycle becomes:

  RED → GREEN → **QUALITY GATE** → REFACTOR → next test

## Rules (MANDATORY)

### 1. Anti-Mirror Check
Verify tests don't copy production logic. A test that reimplements the
function it tests proves nothing.

BAD (mirror):
  function add(a, b) { return a + b }
  test: expect(add(2,3)).toBe(2 + 3)  // just re-does the math

GOOD (behavior):
  test: expect(add(2,3)).toBe(5)       // asserts known output
  test: expect(add(0,0)).toBe(0)       // boundary
  test: expect(add(-1,1)).toBe(0)      // edge case

### 2. Boundary Analysis (minimum per function)
Every function under test MUST have at least:
- 1 zero/empty/null input test
- 1 boundary value test (MAX, MIN, off-by-one)
- 1 error/exception path test
- 1 happy path test (this is what AI gives you — not enough alone)

### 3. Property-Based Testing (for business logic)
For any function with business logic (calculations, transformations,
validations), add at least one property-based test:

TypeScript: use fast-check
Python: use hypothesis

Example:
  fc.assert(fc.property(fc.integer(), fc.integer(), (a, b) => {
    return add(a, b) === add(b, a)  // commutativity
  }))

Skip for: simple CRUD, UI components, config.

### 4. Mutation Score Check (when available)
If Stryker (JS/TS) or mutmut (Python) is configured:
- Run mutation testing on the new test file
- Target: mutation score >= 80%
- If below 80%: strengthen assertions, add edge cases, re-run

If mutation testing is NOT configured, note it as a recommendation
but don't block.

## Checklist (verify before marking tests complete)

- [ ] No test mirrors production logic
- [ ] Each function has boundary/edge/error tests (not just happy path)
- [ ] Business logic has property-based tests
- [ ] Mutation score >= 80% (if tool available)
- [ ] Tests use real code, not mocks (mocks only for external APIs)
- [ ] Test names describe behavior, not implementation
```

## CLAUDE.md Template Update

Add to `custom/templates/CLAUDE.md`:

```markdown
## Testing Rules (ALWAYS APPLY)

After every GREEN phase in TDD, run the test-quality-gate:
1. Anti-mirror check: tests must not reimplement production logic
2. Boundary analysis: zero, null, empty, MAX, error paths — per function
3. Property-based tests for business logic (fast-check / hypothesis)
4. Mutation score >= 80% if Stryker/mutmut is configured
5. No mocks except for external APIs

Test quality gate applies to ALL workflows: subagent-driven-development,
dispatching-parallel-agents, spawn-team, agent-teams, iterative-development.
If you write tests, you run the gate. No exceptions.
```

## Migration Plan

1. **Remove upstream/ directory** — no more subtrees
2. **Keep custom/** — already has the right structure
3. **Rewrite install.sh** — compositor logic
4. **Add sources.json** — upstream registry
5. **Create test-quality-gate skill** — in custom/skills/
6. **Update templates/CLAUDE.md** — add testing rules
7. **Port from claude-devkit**: real-testing, code-documentation, pre-push hook, setup-project.sh
8. **Test**: run install.sh on clean ~/.claude/, verify everything works
9. **Commit and push**

## What Gets Deleted

- `upstream/claude-bootstrap/` (2000+ files) → pulled at install time
- `upstream/marvin-template/` (100+ files) → pulled at install time
- `update.sh` → replaced by `install.sh --update`
- `.github/workflows/check-upstream.yml` → not needed, install.sh pulls fresh

## MCP Servers

MCP servers are installed via `claude mcp add -s user` (global scope).
The install.sh handles this as a separate step after skills/commands.

### Core MCP (always installed, no questions)

```bash
# context7 — up-to-date docs for any library
claude mcp add context7 -s user -- npx -y @upstash/context7-mcp

# sequential-thinking — structured step-by-step reasoning
claude mcp add sequential-thinking -s user -- npx -y @modelcontextprotocol/server-sequential-thinking

# CodeGraphContext — code relationship analysis
claude mcp add CodeGraphContext -s user -- cgc mcp start

# shadcn — UI component lookup
claude mcp add --transport http shadcn -s user https://www.shadcn.io/api/mcp
```

### Core MCP requiring API key (asks if not set)

```bash
# firecrawl — web scraping, search, crawl
# Option A: hosted (no npx, just URL with key)
claude mcp add firecrawl -s user --url "https://mcp.firecrawl.dev/${FIRECRAWL_API_KEY}/v2/mcp"
# Option B: local npx
claude mcp add firecrawl -s user -e FIRECRAWL_API_KEY=${FIRECRAWL_API_KEY} -- npx -y firecrawl-mcp
```

### Install flow for MCP

```
MCP Servers (global):

  Core (no API key needed):
  ✓ context7              — docs aggiornate per qualsiasi libreria
  ✓ sequential-thinking   — ragionamento strutturato
  ✓ shadcn                — UI component lookup

  Core (API key needed):
  ? CodeGraphContext — requires cgc CLI installed. Found? (auto-detect)
    ✓ Detected at /Library/Frameworks/Python.framework/Versions/3.13/bin/cgc
    ✓ Installed

  ? firecrawl — requires API key.
    Enter FIRECRAWL_API_KEY (or press Enter to skip): fc-xxx
    ✓ Installed (hosted mode)

  Optional (from n8n package, only if n8n selected):
    n8n-mcp-prod — requires N8N_API_URL + N8N_API_KEY
    n8n-mcp-dev  — requires N8N_API_URL + N8N_API_KEY
```

### Idempotency

Before adding an MCP server, check if it already exists:
```bash
claude mcp get <name> 2>/dev/null && echo "already installed" || claude mcp add ...
```

This prevents duplicates on re-install. The `--update` flag re-adds
(overwrites) existing servers to update config.

### API key storage

API keys provided during install are saved to `.env.mcp` (gitignored):
```
FIRECRAWL_API_KEY=fc-xxx
N8N_PROD_API_URL=https://...
N8N_PROD_API_KEY=eyJ...
N8N_DEV_API_URL=https://...
N8N_DEV_API_KEY=eyJ...
```

On `--update`, keys are read from `.env.mcp` instead of re-asking.

## What Gets Added

- `sources.json` — upstream registry
- `custom/skills/test-quality-gate/SKILL.md` — new skill
- `custom/hooks/pre-push` — from claude-devkit
- `custom/scripts/setup-project.sh` — improved from current
- `.choices` — auto-generated, remembers optional selections
- `.env.mcp` — auto-generated, stores MCP API keys (gitignored)
