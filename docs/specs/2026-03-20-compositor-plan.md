# badcoders-setup Compositor Redesign — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rewrite badcoders-setup from subtree-based to compositor architecture — lightweight orchestrator that pulls upstream repos at install time, installs MCP servers, and applies custom overrides.

**Architecture:** `install.sh` reads `sources.json`, clones/pulls repos to `~/.cache/badcoders-setup/`, copies skills/commands/hooks to `~/.claude/` with priority system (last write wins), then applies `custom/` overrides. MCP servers installed via `claude mcp add`. Optional packages prompted interactively, choices persisted in `.choices`.

**Tech Stack:** Bash, jq, git, `claude` CLI (for MCP)

---

### Task 1: Clean Up — Remove Subtree Upstream

**Files:**
- Delete: `upstream/claude-bootstrap/` (entire directory)
- Delete: `upstream/marvin-template/` (entire directory)
- Delete: `update.sh`
- Delete: `.github/` (upstream check workflow)

- [ ] **Step 1: Remove upstream directories and old files**

```bash
cd ~/badcoders-setup
rm -rf upstream/
rm -f update.sh
rm -rf .github/
```

- [ ] **Step 2: Verify only custom content remains**

```bash
ls ~/badcoders-setup/
# Expected: README.md, custom/, install.sh, setup-project.sh, _project_specs/, docs/, integrations/
```

- [ ] **Step 3: Commit**

```bash
git add -A
git commit -m "refactor: remove subtree upstreams, prepare for compositor architecture"
```

---

### Task 2: Create sources.json

**Files:**
- Create: `sources.json`

- [ ] **Step 1: Create sources.json**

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
  ],
  "mcp": {
    "core": [
      {
        "name": "context7",
        "command": "claude mcp add context7 -s user -- npx -y @upstash/context7-mcp",
        "description": "Docs aggiornate per qualsiasi libreria"
      },
      {
        "name": "sequential-thinking",
        "command": "claude mcp add sequential-thinking -s user -- npx -y @modelcontextprotocol/server-sequential-thinking",
        "description": "Ragionamento strutturato step-by-step"
      },
      {
        "name": "shadcn",
        "command": "claude mcp add --transport http shadcn -s user https://www.shadcn.io/api/mcp",
        "description": "UI component lookup"
      }
    ],
    "core_with_detection": [
      {
        "name": "CodeGraphContext",
        "detect": "command -v cgc",
        "command": "claude mcp add CodeGraphContext -s user -- cgc mcp start",
        "description": "Analisi relazioni nel codice (richiede cgc CLI)"
      }
    ],
    "core_with_key": [
      {
        "name": "firecrawl",
        "env_var": "FIRECRAWL_API_KEY",
        "command_template": "claude mcp add firecrawl -s user -e FIRECRAWL_API_KEY=${FIRECRAWL_API_KEY} -- npx -y firecrawl-mcp",
        "description": "Web scraping, search, crawl"
      }
    ]
  }
}
```

- [ ] **Step 2: Commit**

```bash
git add sources.json
git commit -m "feat: add sources.json upstream registry"
```

---

### Task 3: Create .gitignore

**Files:**
- Create or modify: `.gitignore`

- [ ] **Step 1: Create .gitignore with generated files**

```
.choices
.env.mcp
```

- [ ] **Step 2: Commit**

```bash
git add .gitignore
git commit -m "chore: add .gitignore for generated files"
```

---

### Task 4: Rewrite install.sh — Core Logic

This is the main script. Build it in stages.

**Files:**
- Rewrite: `install.sh`

- [ ] **Step 1: Write install.sh with argument parsing and helper functions**

```bash
#!/usr/bin/env bash
set -euo pipefail

# ── Configuration ─────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CACHE_DIR="$HOME/.cache/badcoders-setup"
CLAUDE_DIR="$HOME/.claude"
CHOICES_FILE="$SCRIPT_DIR/.choices"
ENV_MCP_FILE="$SCRIPT_DIR/.env.mcp"
SOURCES_FILE="$SCRIPT_DIR/sources.json"

# Flags
UPDATE=false
RESET=false
DRY_RUN=false
NO_INTERACTIVE=false

# Counters
SKILL_COUNT=0
COMMAND_COUNT=0
HOOK_COUNT=0
CUSTOM_COUNT=0

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# ── Parse arguments ───────────────────────────────────────────
for arg in "$@"; do
    case "$arg" in
        --update)  UPDATE=true ;;
        --reset)   RESET=true ;;
        --dry-run) DRY_RUN=true ;;
        --no-interactive) NO_INTERACTIVE=true ;;
        -h|--help)
            echo "Usage: ./install.sh [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --update          Pull latest from all selected sources"
            echo "  --reset           Re-choose optional packages"
            echo "  --dry-run         Show what would happen without copying"
            echo "  --no-interactive  Install everything (CI/automation)"
            echo "  -h, --help        Show this help"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg"
            exit 1
            ;;
    esac
done

# ── Helper functions ──────────────────────────────────────────
log()        { echo -e "$1"; }
log_header() { echo -e "\n${CYAN}$1${NC}"; }
log_ok()     { echo -e "  ${GREEN}✓${NC} $1"; }
log_skip()   { echo -e "  ${YELLOW}⏭${NC} $1"; }
log_ask()    { echo -e "  ${BLUE}?${NC} $1"; }
log_warn()   { echo -e "  ${YELLOW}⚠${NC} $1"; }

make_dir() {
    if ! $DRY_RUN; then
        mkdir -p "$1"
    fi
}

# Clone or pull a git repo into cache
clone_or_pull() {
    local name="$1"
    local repo="$2"
    local dest="$CACHE_DIR/$name"

    if [ -d "$dest/.git" ]; then
        if $DRY_RUN; then
            echo "  [dry-run] Would pull: $repo"
        else
            git -C "$dest" pull --quiet 2>/dev/null || git -C "$dest" fetch --quiet
            git -C "$dest" reset --hard origin/main --quiet 2>/dev/null || \
            git -C "$dest" reset --hard origin/master --quiet 2>/dev/null || true
        fi
    else
        if $DRY_RUN; then
            echo "  [dry-run] Would clone: $repo"
        else
            make_dir "$CACHE_DIR"
            git clone --depth 1 --quiet "https://github.com/$repo.git" "$dest" 2>/dev/null
        fi
    fi
}

# Install skills from a directory (folder/SKILL.md format)
install_skills_folder() {
    local src_dir="$1"
    [ -d "$src_dir" ] || return 0
    for skill_dir in "$src_dir"/*/; do
        [ -d "$skill_dir" ] || continue
        if [ -f "$skill_dir/SKILL.md" ]; then
            local skill_name
            skill_name=$(basename "$skill_dir")
            if $DRY_RUN; then
                echo "    [dry-run] Skill: $skill_name"
            else
                rm -rf "$CLAUDE_DIR/skills/$skill_name"
                cp -r "${skill_dir%/}" "$CLAUDE_DIR/skills/"
            fi
            SKILL_COUNT=$((SKILL_COUNT + 1))
        fi
    done
}

# Install flat .md skills (convert to folder/SKILL.md)
install_skills_flat() {
    local src_dir="$1"
    [ -d "$src_dir" ] || return 0
    for skill_file in "$src_dir"/*.md; do
        [ -f "$skill_file" ] || continue
        local filename
        filename=$(basename "$skill_file")
        [[ "$filename" == _* ]] && continue
        local skill_name="${filename%.md}"
        if $DRY_RUN; then
            echo "    [dry-run] Skill (flat): $skill_name"
        else
            mkdir -p "$CLAUDE_DIR/skills/$skill_name"
            cp "$skill_file" "$CLAUDE_DIR/skills/$skill_name/SKILL.md"
        fi
        SKILL_COUNT=$((SKILL_COUNT + 1))
    done
}

# Install commands
install_commands() {
    local src_dir="$1"
    [ -d "$src_dir" ] || return 0
    for cmd_file in "$src_dir"/*.md; do
        [ -f "$cmd_file" ] || continue
        if $DRY_RUN; then
            echo "    [dry-run] Command: $(basename "$cmd_file" .md)"
        else
            cp "$cmd_file" "$CLAUDE_DIR/commands/"
        fi
        COMMAND_COUNT=$((COMMAND_COUNT + 1))
    done
}

# Install hooks
install_hooks() {
    local src_dir="$1"
    [ -d "$src_dir" ] || return 0
    for hook_item in "$src_dir"/*; do
        [ -e "$hook_item" ] || continue
        local item_name
        item_name=$(basename "$hook_item")
        if [ -d "$hook_item" ]; then
            if $DRY_RUN; then
                echo "    [dry-run] Hook dir: $item_name"
            else
                mkdir -p "$CLAUDE_DIR/hooks/$item_name"
                cp -r "$hook_item"/* "$CLAUDE_DIR/hooks/$item_name/" 2>/dev/null || true
                find "$CLAUDE_DIR/hooks/$item_name" -type f -exec chmod +x {} \; 2>/dev/null || true
            fi
        else
            if $DRY_RUN; then
                echo "    [dry-run] Hook: $item_name"
            else
                cp "$hook_item" "$CLAUDE_DIR/hooks/"
                chmod +x "$CLAUDE_DIR/hooks/$item_name" 2>/dev/null || true
            fi
        fi
        HOOK_COUNT=$((HOOK_COUNT + 1))
    done
}

# Ask yes/no with .choices persistence
ask_choice() {
    local name="$1"
    local emoji="$2"
    local description="$3"
    local repo_info="${4:-}"

    # Check .choices file
    if [ -f "$CHOICES_FILE" ]; then
        local saved
        saved=$(grep "^${name}=" "$CHOICES_FILE" 2>/dev/null | cut -d= -f2 || true)
        if [ -n "$saved" ] && ! $RESET; then
            if [ "$saved" = "yes" ]; then
                return 0
            else
                return 1
            fi
        fi
    fi

    if $NO_INTERACTIVE; then
        echo "${name}=yes" >> "$CHOICES_FILE"
        return 0
    fi

    echo ""
    echo -e "  ${emoji} ${CYAN}${name}${NC}${repo_info:+ ($repo_info)}"
    echo -e "     $description"
    printf "     Install? (y/N): "
    read -r answer
    case "$answer" in
        [yY]|[yY][eE][sS])
            echo "${name}=yes" >> "$CHOICES_FILE"
            return 0
            ;;
        *)
            echo "${name}=no" >> "$CHOICES_FILE"
            return 1
            ;;
    esac
}

# Load .env.mcp
load_env_mcp() {
    if [ -f "$ENV_MCP_FILE" ]; then
        set -a
        # shellcheck source=/dev/null
        source "$ENV_MCP_FILE"
        set +a
    fi
}

# Save a key to .env.mcp
save_env_mcp() {
    local key="$1"
    local value="$2"
    if [ -f "$ENV_MCP_FILE" ]; then
        # Remove old entry
        grep -v "^${key}=" "$ENV_MCP_FILE" > "${ENV_MCP_FILE}.tmp" 2>/dev/null || true
        mv "${ENV_MCP_FILE}.tmp" "$ENV_MCP_FILE"
    fi
    echo "${key}=${value}" >> "$ENV_MCP_FILE"
}

# Install MCP server (idempotent)
install_mcp() {
    local name="$1"
    shift
    if $DRY_RUN; then
        echo "    [dry-run] MCP: $name"
        return 0
    fi
    # Check if already exists
    if claude mcp get "$name" >/dev/null 2>&1; then
        if $UPDATE; then
            claude mcp remove "$name" -s user 2>/dev/null || true
            eval "$@"
        fi
        return 0
    fi
    eval "$@"
}
```

- [ ] **Step 2: Add main install flow**

Append to install.sh:

```bash
# ── Preflight ─────────────────────────────────────────────────
if ! command -v jq &>/dev/null; then
    log "${RED}Error: jq is required. Install with: brew install jq${NC}"
    exit 1
fi

if ! command -v git &>/dev/null; then
    log "${RED}Error: git is required.${NC}"
    exit 1
fi

if [ ! -f "$SOURCES_FILE" ]; then
    log "${RED}Error: sources.json not found at $SOURCES_FILE${NC}"
    exit 1
fi

# Reset choices if requested
if $RESET && [ -f "$CHOICES_FILE" ]; then
    rm "$CHOICES_FILE"
fi

# Load saved MCP keys
load_env_mcp

# ── Header ────────────────────────────────────────────────────
echo ""
echo -e "${CYAN}================================================================${NC}"
echo -e "${CYAN}  badcoders-setup — Compositor Install${NC}"
echo -e "${CYAN}================================================================${NC}"
echo ""

if $DRY_RUN; then
    log "[DRY RUN MODE — no files will be modified]"
    echo ""
fi

# ── Create directory structure ────────────────────────────────
make_dir "$CLAUDE_DIR/skills"
make_dir "$CLAUDE_DIR/commands"
make_dir "$CLAUDE_DIR/hooks"

# ══════════════════════════════════════════════════════════════
# PHASE 1: Core Sources (automatic)
# ══════════════════════════════════════════════════════════════
log_header "Installing core sources..."

# claude-bootstrap
log ""
log "  Pulling claude-bootstrap (alinaqi/claude-bootstrap)..."
clone_or_pull "claude-bootstrap" "alinaqi/claude-bootstrap"
install_skills_folder "$CACHE_DIR/claude-bootstrap/skills"
install_commands "$CACHE_DIR/claude-bootstrap/commands"
install_hooks "$CACHE_DIR/claude-bootstrap/hooks"
log_ok "claude-bootstrap installed"

# marvin-template
log ""
log "  Pulling marvin-template (SterlingChin/marvin-template)..."
clone_or_pull "marvin-template" "SterlingChin/marvin-template"
install_skills_flat "$CACHE_DIR/marvin-template/.claude/skills"
install_skills_folder "$CACHE_DIR/marvin-template/skills"
log_ok "marvin-template installed"

# ══════════════════════════════════════════════════════════════
# PHASE 2: Optional Sources (interactive)
# ══════════════════════════════════════════════════════════════
log_header "Optional packages:"

# Marketing Skills
if ask_choice "marketing-skills" "🎯" "34 skills: copywriting, SEO, CRO, paid-ads + 60 tool integrations" "coreyhaines31/marketingskills"; then
    log "  Pulling marketing-skills..."
    clone_or_pull "marketing-skills" "coreyhaines31/marketingskills"
    install_skills_folder "$CACHE_DIR/marketing-skills/skills"
    # Install _marketing-tools as a special skill
    if [ -d "$CACHE_DIR/marketing-skills/_marketing-tools" ] && ! $DRY_RUN; then
        cp -r "$CACHE_DIR/marketing-skills/_marketing-tools" "$CLAUDE_DIR/skills/"
    fi
    log_ok "Marketing skills installed"
else
    log_skip "Marketing skills skipped"
fi

# BMAD
if ask_choice "bmad" "📋" "Agile PM: *pm, *architect, *dev, *qa agents + 35 workflows"; then
    if $DRY_RUN; then
        echo "  [dry-run] Would run: npx bmad-method install"
    else
        npx bmad-method install 2>/dev/null || log_warn "BMAD install failed. Try later: npx bmad-method install"
    fi
    log_ok "BMAD installed"
else
    log_skip "BMAD skipped"
fi

# n8n
if ask_choice "n8n" "🔧" "Debug workflows, sync, dev manager scripts + MCP servers"; then
    # Install local n8n skills/scripts
    if [ -d "$SCRIPT_DIR/custom/integrations/n8n" ]; then
        if [ -d "$SCRIPT_DIR/custom/integrations/n8n/skills" ]; then
            install_skills_folder "$SCRIPT_DIR/custom/integrations/n8n/skills"
        fi
    fi
    # Ask for n8n MCP config
    if [ -z "${N8N_PROD_API_URL:-}" ]; then
        echo ""
        log_ask "n8n Production instance URL (press Enter to skip):"
        printf "     "
        read -r N8N_PROD_API_URL
        if [ -n "$N8N_PROD_API_URL" ]; then
            printf "     n8n Production API key: "
            read -r N8N_PROD_API_KEY
            save_env_mcp "N8N_PROD_API_URL" "$N8N_PROD_API_URL"
            save_env_mcp "N8N_PROD_API_KEY" "$N8N_PROD_API_KEY"
        fi
    fi
    if [ -n "${N8N_PROD_API_URL:-}" ] && [ -n "${N8N_PROD_API_KEY:-}" ]; then
        install_mcp "n8n-mcp-prod" "claude mcp add n8n-mcp-prod -s user -e N8N_API_URL='$N8N_PROD_API_URL' -e N8N_API_KEY='$N8N_PROD_API_KEY' -e MCP_MODE=stdio -e LOG_LEVEL=error -e DISABLE_CONSOLE_OUTPUT=true -- npx n8n-mcp"
        log_ok "n8n-mcp-prod MCP installed"
    fi
    if [ -z "${N8N_DEV_API_URL:-}" ]; then
        log_ask "n8n Dev instance URL (press Enter to skip):"
        printf "     "
        read -r N8N_DEV_API_URL
        if [ -n "$N8N_DEV_API_URL" ]; then
            printf "     n8n Dev API key: "
            read -r N8N_DEV_API_KEY
            save_env_mcp "N8N_DEV_API_URL" "$N8N_DEV_API_URL"
            save_env_mcp "N8N_DEV_API_KEY" "$N8N_DEV_API_KEY"
        fi
    fi
    if [ -n "${N8N_DEV_API_URL:-}" ] && [ -n "${N8N_DEV_API_KEY:-}" ]; then
        install_mcp "n8n-mcp-dev" "claude mcp add n8n-mcp-dev -s user -e N8N_API_URL='$N8N_DEV_API_URL' -e N8N_API_KEY='$N8N_DEV_API_KEY' -e MCP_MODE=stdio -e LOG_LEVEL=error -e DISABLE_CONSOLE_OUTPUT=true -- npx n8n-mcp"
        log_ok "n8n-mcp-dev MCP installed"
    fi
    log_ok "n8n integration installed"
else
    log_skip "n8n skipped"
fi

# Archon
if ask_choice "archon" "🤖" "AI agent builder framework with knowledge management" "coleam00/Archon"; then
    clone_or_pull "archon" "coleam00/Archon"
    log_ok "Archon cloned to $CACHE_DIR/archon"
    log_warn "Archon requires manual setup. See: $CACHE_DIR/archon/README.md"
else
    log_skip "Archon skipped"
fi

# ══════════════════════════════════════════════════════════════
# PHASE 3: Custom Overrides (always last, always wins)
# ══════════════════════════════════════════════════════════════
log_header "Applying custom overrides..."

# Custom skills
if [ -d "$SCRIPT_DIR/custom/skills" ]; then
    for item in "$SCRIPT_DIR/custom/skills"/*/; do
        [ -d "$item" ] || continue
        if [ -f "$item/SKILL.md" ]; then
            local_name=$(basename "$item")
            if $DRY_RUN; then
                echo "    [dry-run] Custom skill: $local_name"
            else
                rm -rf "$CLAUDE_DIR/skills/$local_name"
                cp -r "${item%/}" "$CLAUDE_DIR/skills/"
            fi
            CUSTOM_COUNT=$((CUSTOM_COUNT + 1))
        fi
    done
fi

# Custom commands
if [ -d "$SCRIPT_DIR/custom/commands" ]; then
    for cmd_file in "$SCRIPT_DIR/custom/commands"/*.md; do
        [ -f "$cmd_file" ] || continue
        if $DRY_RUN; then
            echo "    [dry-run] Custom command: $(basename "$cmd_file" .md)"
        else
            cp "$cmd_file" "$CLAUDE_DIR/commands/"
        fi
        CUSTOM_COUNT=$((CUSTOM_COUNT + 1))
    done
fi

# Custom hooks
if [ -d "$SCRIPT_DIR/custom/hooks" ]; then
    for hook_file in "$SCRIPT_DIR/custom/hooks"/*; do
        [ -f "$hook_file" ] || continue
        if $DRY_RUN; then
            echo "    [dry-run] Custom hook: $(basename "$hook_file")"
        else
            cp "$hook_file" "$CLAUDE_DIR/hooks/"
            chmod +x "$CLAUDE_DIR/hooks/$(basename "$hook_file")" 2>/dev/null || true
        fi
        CUSTOM_COUNT=$((CUSTOM_COUNT + 1))
    done
fi

if [ "$CUSTOM_COUNT" -gt 0 ]; then
    log_ok "$CUSTOM_COUNT custom overrides applied"
else
    log_skip "No custom overrides found"
fi

# ══════════════════════════════════════════════════════════════
# PHASE 4: MCP Servers
# ══════════════════════════════════════════════════════════════
log_header "MCP Servers (global)..."

if command -v claude &>/dev/null; then
    # Core MCP — no key needed
    log ""
    log "  Core (no API key needed):"
    install_mcp "context7" "claude mcp add context7 -s user -- npx -y @upstash/context7-mcp"
    log_ok "context7"
    install_mcp "sequential-thinking" "claude mcp add sequential-thinking -s user -- npx -y @modelcontextprotocol/server-sequential-thinking"
    log_ok "sequential-thinking"
    install_mcp "shadcn" "claude mcp add --transport http shadcn -s user https://www.shadcn.io/api/mcp"
    log_ok "shadcn"

    # CodeGraphContext — auto-detect cgc
    log ""
    log "  Core (auto-detect):"
    if command -v cgc &>/dev/null; then
        CGC_PATH=$(command -v cgc)
        install_mcp "CodeGraphContext" "claude mcp add CodeGraphContext -s user -- $CGC_PATH mcp start"
        log_ok "CodeGraphContext (found at $CGC_PATH)"
    else
        log_skip "CodeGraphContext (cgc CLI not found — install: pip install code-graph-context)"
    fi

    # Firecrawl — needs API key
    log ""
    log "  Core (API key needed):"
    if [ -z "${FIRECRAWL_API_KEY:-}" ]; then
        if ! $NO_INTERACTIVE; then
            printf "  Enter FIRECRAWL_API_KEY (press Enter to skip): "
            read -r FIRECRAWL_API_KEY
            if [ -n "$FIRECRAWL_API_KEY" ]; then
                save_env_mcp "FIRECRAWL_API_KEY" "$FIRECRAWL_API_KEY"
            fi
        fi
    fi
    if [ -n "${FIRECRAWL_API_KEY:-}" ]; then
        install_mcp "firecrawl" "claude mcp add firecrawl -s user -e FIRECRAWL_API_KEY='$FIRECRAWL_API_KEY' -- npx -y firecrawl-mcp"
        log_ok "firecrawl"
    else
        log_skip "firecrawl (no API key)"
    fi
else
    log_warn "claude CLI not found — MCP servers skipped"
    log "  Install: https://claude.ai/install"
fi

# ══════════════════════════════════════════════════════════════
# PHASE 5: Summary
# ══════════════════════════════════════════════════════════════
echo ""
echo -e "${CYAN}================================================================${NC}"
if $DRY_RUN; then
    echo -e "${CYAN}  Dry Run Summary${NC}"
else
    echo -e "${CYAN}  Installation Complete!${NC}"
fi
echo -e "${CYAN}================================================================${NC}"
echo ""
echo "  Skills:    $SKILL_COUNT installed"
echo "  Commands:  $COMMAND_COUNT installed"
echo "  Hooks:     $HOOK_COUNT installed"
if [ "$CUSTOM_COUNT" -gt 0 ]; then
    echo "  Custom:    $CUSTOM_COUNT overrides applied"
fi
echo ""
if ! $DRY_RUN; then
    echo "  Files installed to: $CLAUDE_DIR"
    echo ""
    echo "  Run ./install.sh --update  to pull latest from all sources"
    echo "  Run ./install.sh --reset   to re-choose optional packages"
fi
echo ""
```

- [ ] **Step 3: Make executable and test dry-run**

```bash
chmod +x install.sh
./install.sh --dry-run
```

Expected: Shows what would be cloned/installed without touching anything.

- [ ] **Step 4: Commit**

```bash
git add install.sh
git commit -m "feat: rewrite install.sh as compositor with priority system"
```

---

### Task 5: Create test-quality-gate Skill

**Files:**
- Create: `custom/skills/test-quality-gate/SKILL.md`

- [ ] **Step 1: Create the skill directory and file**

```bash
mkdir -p ~/badcoders-setup/custom/skills/test-quality-gate
```

Write `custom/skills/test-quality-gate/SKILL.md`:

```markdown
---
name: test-quality-gate
description: >
  Validates test quality after TDD green phase. Use after every test suite
  is written — automatically triggered after GREEN in TDD cycle. Enforces
  anti-mirror checks, boundary analysis, property-based testing, and
  mutation score. Applies to ALL workflows: subagent-driven-development,
  dispatching-parallel-agents, spawn-team, agent-teams, iterative-development.
---

# Test Quality Gate

## When This Runs

After every GREEN phase in TDD. The cycle becomes:

    RED → GREEN → **QUALITY GATE** → REFACTOR → next test

This is NOT optional. If you write tests, you run the gate.

## Rules (MANDATORY)

### 1. Anti-Mirror Check

Verify tests don't copy production logic. A test that reimplements the
function it tests proves nothing.

BAD (mirror — test re-does the calculation):
```typescript
function calculateTotal(price: number, tax: number) { return price * (1 + tax) }
// Test mirrors the logic:
expect(calculateTotal(100, 0.2)).toBe(100 * (1 + 0.2))
```

GOOD (behavior — test asserts known outputs):
```typescript
expect(calculateTotal(100, 0.2)).toBe(120)
expect(calculateTotal(0, 0.2)).toBe(0)
expect(calculateTotal(100, 0)).toBe(100)
```

### 2. Boundary Analysis (minimum per function)

Every function under test MUST have at least:
- 1 zero/empty/null input test
- 1 boundary value test (MAX, MIN, off-by-one)
- 1 error/exception path test
- 1 happy path test (this is what AI gives you. not enough alone)

```typescript
// Example for a paginate(items, page, pageSize) function:
test('empty array returns empty page', () => { ... })           // zero
test('page beyond last returns empty', () => { ... })           // boundary
test('negative page throws', () => { ... })                     // error
test('first page returns correct items', () => { ... })         // happy
```

### 3. Property-Based Testing (for business logic)

For any function with business logic (calculations, transformations,
validations), add at least one property-based test.

TypeScript: use fast-check
Python: use hypothesis

```typescript
import fc from 'fast-check'

test('discount is always between 0 and original price', () => {
  fc.assert(fc.property(
    fc.float({ min: 0, max: 10000 }),
    fc.float({ min: 0, max: 1 }),
    (price, rate) => {
      const result = applyDiscount(price, rate)
      return result >= 0 && result <= price
    }
  ))
})
```

Skip property-based for: simple CRUD, UI components, config files.

### 4. Mutation Score Check (when available)

If Stryker (JS/TS) or mutmut (Python) is configured in the project:
- Run mutation testing on the new/modified test file
- Target: mutation score >= 80%
- Below 80%: strengthen assertions, add edge cases, re-run

If mutation testing is NOT configured, log a recommendation but don't block.

```bash
# JS/TS
npx stryker run --mutate "src/path/to/file.ts"

# Python
mutmut run --paths-to-mutate=src/path/to/file.py
```

### 5. No Mock Abuse

- Mocks ONLY for external APIs (third-party services, network calls)
- Database: use real DB or test containers, NOT mocks
- Internal modules: use real implementations, NOT mocks
- If you need to mock more than 2 things, the design is too coupled

## Checklist

Before marking tests complete, verify ALL:

- [ ] No test mirrors production logic (anti-mirror)
- [ ] Each function has zero/boundary/error/happy tests
- [ ] Business logic has property-based tests (fast-check / hypothesis)
- [ ] Mutation score >= 80% (if tool configured)
- [ ] Mocks only for external APIs
- [ ] Test names describe behavior, not implementation
- [ ] Tests run independently (no shared mutable state)
```

- [ ] **Step 2: Commit**

```bash
git add custom/skills/test-quality-gate/
git commit -m "feat: add test-quality-gate skill for post-TDD quality validation"
```

---

### Task 6: Port real-testing Skill from claude-devkit

**Files:**
- Create: `custom/skills/real-testing/SKILL.md`

- [ ] **Step 1: Copy from devkit (already exists at /tmp/claude-devkit-review)**

```bash
mkdir -p ~/badcoders-setup/custom/skills/real-testing
cp /tmp/claude-devkit-review/skills/real-testing/SKILL.md ~/badcoders-setup/custom/skills/real-testing/SKILL.md
```

- [ ] **Step 2: Commit**

```bash
git add custom/skills/real-testing/
git commit -m "feat: port real-testing skill from claude-devkit"
```

---

### Task 7: Port pre-push Hook from claude-devkit

**Files:**
- Create: `custom/hooks/pre-push`

- [ ] **Step 1: Copy pre-push hook**

```bash
mkdir -p ~/badcoders-setup/custom/hooks
cp /tmp/claude-devkit-review/hooks/pre-push ~/badcoders-setup/custom/hooks/pre-push
chmod +x ~/badcoders-setup/custom/hooks/pre-push
```

- [ ] **Step 2: Commit**

```bash
git add custom/hooks/
git commit -m "feat: port pre-push code review hook from claude-devkit"
```

---

### Task 8: Update CLAUDE.md Template with Testing Rules

**Files:**
- Create or update: `custom/templates/CLAUDE.md`

- [ ] **Step 1: Create templates directory and CLAUDE.md**

```bash
mkdir -p ~/badcoders-setup/custom/templates
```

Write `custom/templates/CLAUDE.md`:

```markdown
# {{PROJECT_NAME}}

## Quick Facts
- **Stack**: {{STACK}}
- **Test Command**: `npm run test`
- **Lint Command**: `npm run lint`
- **Build Command**: `npm run build`

## Key Directories
- `src/` — Source code
- `tests/` — Test files

## Testing Rules (ALWAYS APPLY)

After every GREEN phase in TDD, run the test-quality-gate:
1. Anti-mirror check: tests must not reimplement production logic
2. Boundary analysis: zero, null, empty, MAX, error paths per function
3. Property-based tests for business logic (fast-check / hypothesis)
4. Mutation score >= 80% if Stryker/mutmut is configured
5. No mocks except for external APIs

Test quality gate applies to ALL workflows: subagent-driven-development,
dispatching-parallel-agents, spawn-team, agent-teams, iterative-development.
If you write tests, you run the gate. No exceptions.

## Code Style
- TypeScript strict mode when applicable
- Prefer small functions (< 20 lines)
- DRY, YAGNI, KISS
```

- [ ] **Step 2: Commit**

```bash
git add custom/templates/
git commit -m "feat: add CLAUDE.md template with testing quality gate rules"
```

---

### Task 9: Clean Up Old Files

**Files:**
- Delete: `setup-project.sh` (top-level, will be in custom/scripts/)
- Delete: `_project_specs/` (project-specific, not needed in compositor)
- Delete: `integrations/` (moved to custom/integrations/ if needed)

- [ ] **Step 1: Move setup-project.sh to custom/scripts if worth keeping**

```bash
mkdir -p ~/badcoders-setup/custom/scripts
# Keep if useful, otherwise delete
mv ~/badcoders-setup/setup-project.sh ~/badcoders-setup/custom/scripts/setup-project.sh 2>/dev/null || true
```

- [ ] **Step 2: Remove project-specific state**

```bash
rm -rf ~/badcoders-setup/_project_specs/
rm -rf ~/badcoders-setup/integrations/
```

- [ ] **Step 3: Commit**

```bash
git add -A
git commit -m "refactor: clean up old files, move setup-project to custom/scripts"
```

---

### Task 10: Update README

**Files:**
- Rewrite: `README.md`

- [ ] **Step 1: Write new README**

```markdown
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
└── templates/        # CLAUDE.md template for new projects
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
```

- [ ] **Step 2: Commit**

```bash
git add README.md
git commit -m "docs: rewrite README for compositor architecture"
```

---

### Task 11: Full Integration Test

- [ ] **Step 1: Backup current ~/.claude**

```bash
cp -r ~/.claude ~/.claude.backup.$(date +%Y%m%d)
```

- [ ] **Step 2: Run install with dry-run first**

```bash
cd ~/badcoders-setup
./install.sh --dry-run
```

Verify output shows: core sources, optional prompts, MCP servers, summary.

- [ ] **Step 3: Run real install**

```bash
./install.sh
```

Answer the optional prompts. Verify:
- Skills appear in `~/.claude/skills/`
- Commands appear in `~/.claude/commands/`
- MCP servers show in `claude mcp list`
- `.choices` file created with selections
- Custom overrides (test-quality-gate, real-testing) present

- [ ] **Step 4: Run update**

```bash
./install.sh --update
```

Verify: pulls latest without re-asking optional choices.

- [ ] **Step 5: Verify in Claude Code**

```bash
claude
# Type: /test-quality-gate — should show the skill
# Type: /start — should work (custom command)
# Type: /help — should show available commands
```

- [ ] **Step 6: Final commit if any fixes needed**

```bash
git add -A
git commit -m "fix: integration test fixes"
```

---

### Task 12: Push

- [ ] **Step 1: Push to remote**

```bash
cd ~/badcoders-setup
git push origin main
```
