#!/usr/bin/env bash

# badcoders-setup — Claude Code Compositor Installer
# Installs skills, commands, hooks and MCP servers into ~/.claude/
# Priority (last write wins): bootstrap → marvin → optional → custom overrides

set -euo pipefail

# ── Colors ────────────────────────────────────────────────────────────────────

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# ── Configuration ─────────────────────────────────────────────────────────────

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="$HOME/.claude"
CACHE_DIR="$HOME/.cache/badcoders-setup"
CHOICES_FILE="$SCRIPT_DIR/.choices"
ENV_MCP_FILE="$SCRIPT_DIR/.env.mcp"
SOURCES_JSON="$SCRIPT_DIR/sources.json"
CUSTOM_DIR="$SCRIPT_DIR/custom"

# Flags
DRY_RUN=false
NO_INTERACTIVE=false
DO_UPDATE=false
DO_RESET=false

# Counters
SKILL_COUNT=0
COMMAND_COUNT=0
HOOK_COUNT=0
CUSTOM_COUNT=0
MCP_COUNT=0

# ── Arg parsing ───────────────────────────────────────────────────────────────

for arg in "$@"; do
    case "$arg" in
        --update)
            DO_UPDATE=true
            ;;
        --reset)
            DO_RESET=true
            ;;
        --dry-run)
            DRY_RUN=true
            ;;
        --no-interactive)
            NO_INTERACTIVE=true
            ;;
        -h|--help)
            echo "Usage: ./install.sh [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --update          Pull latest for previously-chosen sources, skip prompts"
            echo "  --reset           Delete saved choices and re-ask all optional prompts"
            echo "  --dry-run         Show what would happen without modifying anything"
            echo "  --no-interactive  Skip all prompts, install everything"
            echo "  -h, --help        Show this help message"
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $arg${NC}"
            echo "Run ./install.sh --help for usage"
            exit 1
            ;;
    esac
done

# ── Logging helpers ───────────────────────────────────────────────────────────

log_header() {
    echo ""
    echo -e "${BLUE}══════════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}══════════════════════════════════════════════════════════════${NC}"
}

log_section() {
    echo ""
    echo -e "${CYAN}── $1${NC}"
}

log_ok() {
    echo -e "  ${GREEN}+${NC} $1"
}

log_skip() {
    echo -e "  ${YELLOW}o${NC} $1"
}

log_warn() {
    echo -e "  ${YELLOW}!${NC} $1"
}

log_err() {
    echo -e "  ${RED}x${NC} $1"
}

log_dry() {
    echo -e "  ${YELLOW}[dry-run]${NC} $1"
}

# ── .choices helpers ──────────────────────────────────────────────────────────

get_choice() {
    local name="$1"
    if [ -f "$CHOICES_FILE" ]; then
        grep -E "^${name}=" "$CHOICES_FILE" 2>/dev/null | cut -d= -f2 | head -1
    fi
}

save_choice() {
    local name="$1"
    local value="$2"
    if $DRY_RUN; then return; fi
    local tmp
    tmp=$(mktemp)
    grep -v "^${name}=" "$CHOICES_FILE" 2>/dev/null > "$tmp" || true
    echo "${name}=${value}" >> "$tmp"
    mv "$tmp" "$CHOICES_FILE"
}

# ── .env.mcp helpers ──────────────────────────────────────────────────────────

load_env_mcp() {
    if [ -f "$ENV_MCP_FILE" ]; then
        while IFS='=' read -r key value; do
            [[ "$key" =~ ^[[:space:]]*# ]] && continue
            [[ -z "$key" ]] && continue
            export "${key}=${value}"
        done < "$ENV_MCP_FILE"
    fi
}

save_env_mcp() {
    local key="$1"
    local value="$2"
    if $DRY_RUN; then return; fi
    local tmp
    tmp=$(mktemp)
    grep -v "^${key}=" "$ENV_MCP_FILE" 2>/dev/null > "$tmp" || true
    echo "${key}=${value}" >> "$tmp"
    mv "$tmp" "$ENV_MCP_FILE"
}

# ── File operation helpers ────────────────────────────────────────────────────

safe_mkdir() {
    local dir="$1"
    if $DRY_RUN; then
        log_dry "mkdir -p $dir"
        return
    fi
    mkdir -p "$dir"
}

safe_cp_file() {
    local src="$1"
    local dest="$2"
    if $DRY_RUN; then
        log_dry "cp $src -> $dest"
        return
    fi
    cp "$src" "$dest"
}

safe_cp_dir() {
    # Copies src_dir into dest_parent, overwriting dest_parent/basename(src_dir)
    local src="$1"
    local dest_parent="$2"
    local name
    name=$(basename "$src")
    if $DRY_RUN; then
        log_dry "cp -r $src -> $dest_parent/$name"
        return
    fi
    rm -rf "${dest_parent:?}/$name"
    cp -r "$src" "$dest_parent/"
}

# ── clone_or_pull ─────────────────────────────────────────────────────────────

clone_or_pull() {
    local repo="$1"   # e.g. "alinaqi/claude-bootstrap"
    local dest="$2"   # e.g. "$CACHE_DIR/claude-bootstrap"

    if [ -d "$dest/.git" ]; then
        if $DO_UPDATE; then
            log_ok "Pulling latest: $repo"
            if ! $DRY_RUN; then
                git -C "$dest" pull --quiet --ff-only 2>/dev/null || \
                    git -C "$dest" pull --quiet 2>/dev/null || \
                    log_warn "Pull failed for $repo (continuing with cached version)"
            fi
        else
            log_skip "Already cloned: $repo (use --update to refresh)"
        fi
    else
        log_ok "Cloning: $repo"
        if ! $DRY_RUN; then
            safe_mkdir "$(dirname "$dest")"
            git clone --depth 1 "https://github.com/$repo.git" "$dest" --quiet
        else
            log_dry "git clone --depth 1 https://github.com/$repo.git $dest"
        fi
    fi
}

# ── Skill install helpers ─────────────────────────────────────────────────────

install_skill_folder() {
    # Install a skill that is already in folder/SKILL.md format
    local skill_dir="$1"
    local skill_name
    skill_name=$(basename "$skill_dir")
    safe_cp_dir "$skill_dir" "$CLAUDE_DIR/skills"
    log_ok "Skill: $skill_name"
    SKILL_COUNT=$((SKILL_COUNT + 1))
}

install_skill_flat() {
    # Convert a flat *.md file to folder/SKILL.md format
    local skill_file="$1"
    local filename
    filename=$(basename "$skill_file")
    # Skip template/internal files starting with _
    [[ "$filename" == _* ]] && return 0
    local skill_name="${filename%.md}"
    safe_mkdir "$CLAUDE_DIR/skills/$skill_name"
    safe_cp_file "$skill_file" "$CLAUDE_DIR/skills/$skill_name/SKILL.md"
    log_ok "Skill (converted): $skill_name"
    SKILL_COUNT=$((SKILL_COUNT + 1))
}

install_command() {
    local cmd_file="$1"
    safe_cp_file "$cmd_file" "$CLAUDE_DIR/commands/"
    log_ok "Command: $(basename "$cmd_file" .md)"
    COMMAND_COUNT=$((COMMAND_COUNT + 1))
}

install_hook() {
    local hook_file="$1"
    local dest_dir="${2:-$CLAUDE_DIR/hooks}"
    safe_cp_file "$hook_file" "$dest_dir/"
    if ! $DRY_RUN; then
        chmod +x "$dest_dir/$(basename "$hook_file")" 2>/dev/null || true
    fi
    log_ok "Hook: $(basename "$hook_file")"
    HOOK_COUNT=$((HOOK_COUNT + 1))
}

# ── ask_yes_no ────────────────────────────────────────────────────────────────

ask_yes_no() {
    # Returns 0 (yes) or 1 (no)
    local name="$1"
    local prompt="$2"
    local default="${3:-N}"

    # --no-interactive: always yes
    if $NO_INTERACTIVE; then
        return 0
    fi

    # --update: use saved choice, don't re-ask
    if $DO_UPDATE; then
        local saved
        saved=$(get_choice "$name")
        if [ "$saved" = "yes" ]; then
            return 0
        else
            return 1
        fi
    fi

    # Check saved choice (unless --reset cleared them)
    if ! $DO_RESET; then
        local saved
        saved=$(get_choice "$name")
        if [ "$saved" = "yes" ]; then
            echo -e "  ${CYAN}[saved: yes]${NC} $prompt"
            return 0
        elif [ "$saved" = "no" ]; then
            echo -e "  ${CYAN}[saved: no ]${NC} $prompt"
            return 1
        fi
    fi

    # Dry run: don't actually prompt
    if $DRY_RUN; then
        log_dry "Would ask: $prompt"
        return 1
    fi

    # Interactive prompt
    printf "  %b" "${YELLOW}?${NC} $prompt [y/N] "
    read -r answer
    if [ -z "$answer" ]; then
        answer="$default"
    fi
    case "$answer" in
        [yY]|[yY][eE][sS])
            save_choice "$name" "yes"
            return 0
            ;;
        *)
            save_choice "$name" "no"
            return 1
            ;;
    esac
}

# ── MCP helpers ───────────────────────────────────────────────────────────────

mcp_is_registered() {
    local name="$1"
    claude mcp get "$name" &>/dev/null
}

mcp_add() {
    local name="$1"
    shift
    if mcp_is_registered "$name"; then
        if $DO_UPDATE; then
            log_ok "Re-registering MCP: $name"
            if ! $DRY_RUN; then
                claude mcp remove "$name" -s user 2>/dev/null || true
            fi
        else
            log_skip "MCP already registered: $name"
            return 0
        fi
    fi
    log_ok "Adding MCP: $name"
    if ! $DRY_RUN; then
        claude mcp add "$@" || log_warn "Failed to add MCP: $name"
    else
        log_dry "claude mcp add $*"
    fi
    MCP_COUNT=$((MCP_COUNT + 1))
}

# ═════════════════════════════════════════════════════════════════════════════
# PREFLIGHT
# ═════════════════════════════════════════════════════════════════════════════

log_header "badcoders-setup — Claude Code Compositor"

if $DRY_RUN; then
    echo -e "  ${YELLOW}[DRY RUN MODE — no files will be modified]${NC}"
fi

log_section "Preflight checks"

# jq
if ! command -v jq &>/dev/null; then
    log_err "jq is required but not found. Install: brew install jq"
    exit 1
fi
log_ok "jq found"

# git
if ! command -v git &>/dev/null; then
    log_err "git is required but not found."
    exit 1
fi
log_ok "git found"

# claude CLI
CLAUDE_CLI_MISSING=false
if ! command -v claude &>/dev/null; then
    log_warn "claude CLI not found — MCP phase will be skipped"
    CLAUDE_CLI_MISSING=true
else
    log_ok "claude CLI found"
fi

# sources.json
if [ ! -f "$SOURCES_JSON" ]; then
    log_err "sources.json not found at $SOURCES_JSON"
    exit 1
fi
log_ok "sources.json found"

# Load saved MCP env vars
load_env_mcp

# Reset choices if requested
if $DO_RESET && [ -f "$CHOICES_FILE" ]; then
    if ! $DRY_RUN; then
        rm -f "$CHOICES_FILE"
    fi
    log_ok "Choices file deleted (will re-ask all prompts)"
fi

# Create base directories
safe_mkdir "$CLAUDE_DIR/skills"
safe_mkdir "$CLAUDE_DIR/commands"
safe_mkdir "$CLAUDE_DIR/hooks"
safe_mkdir "$CACHE_DIR"

# ═════════════════════════════════════════════════════════════════════════════
# PHASE 1 — CORE SOURCES (automatic, no prompts)
# ═════════════════════════════════════════════════════════════════════════════

log_header "Phase 1 — Core Sources"

# ── claude-bootstrap ─────────────────────────────────────────────────────────

log_section "alinaqi/claude-bootstrap"

BOOTSTRAP_CACHE="$CACHE_DIR/claude-bootstrap"
clone_or_pull "alinaqi/claude-bootstrap" "$BOOTSTRAP_CACHE"

# Skills (folder/SKILL.md format)
if [ -d "$BOOTSTRAP_CACHE/skills" ]; then
    for skill_dir in "$BOOTSTRAP_CACHE/skills"/*/; do
        [ -d "$skill_dir" ] || continue
        [ -f "$skill_dir/SKILL.md" ] || continue
        install_skill_folder "${skill_dir%/}"
    done
fi

# Commands
if [ -d "$BOOTSTRAP_CACHE/commands" ]; then
    for cmd_file in "$BOOTSTRAP_CACHE/commands/"*.md; do
        [ -f "$cmd_file" ] || continue
        install_command "$cmd_file"
    done
fi

# Hooks — top-level files and subdirectories
if [ -d "$BOOTSTRAP_CACHE/hooks" ]; then
    for hook_file in "$BOOTSTRAP_CACHE/hooks/"*; do
        [ -f "$hook_file" ] || continue
        install_hook "$hook_file"
    done
    for hook_subdir in "$BOOTSTRAP_CACHE/hooks"/*/; do
        [ -d "$hook_subdir" ] || continue
        subdir_name=$(basename "$hook_subdir")
        safe_mkdir "$CLAUDE_DIR/hooks/$subdir_name"
        for hook_file in "$hook_subdir"*; do
            [ -f "$hook_file" ] || continue
            install_hook "$hook_file" "$CLAUDE_DIR/hooks/$subdir_name"
        done
    done
fi

# ── marvin-template ───────────────────────────────────────────────────────────

log_section "SterlingChin/marvin-template"

MARVIN_CACHE="$CACHE_DIR/marvin-template"
clone_or_pull "SterlingChin/marvin-template" "$MARVIN_CACHE"

# Flat skills: .claude/skills/*.md → convert to folder/SKILL.md
if [ -d "$MARVIN_CACHE/.claude/skills" ]; then
    for skill_file in "$MARVIN_CACHE/.claude/skills/"*.md; do
        [ -f "$skill_file" ] || continue
        install_skill_flat "$skill_file"
    done
fi

# Folder-format skills: skills/*/SKILL.md
if [ -d "$MARVIN_CACHE/skills" ]; then
    for skill_dir in "$MARVIN_CACHE/skills"/*/; do
        [ -d "$skill_dir" ] || continue
        [ -f "$skill_dir/SKILL.md" ] || continue
        install_skill_folder "${skill_dir%/}"
    done
fi

# ═════════════════════════════════════════════════════════════════════════════
# PHASE 2 — OPTIONAL SOURCES (interactive, choices saved)
# ═════════════════════════════════════════════════════════════════════════════

log_header "Phase 2 — Optional Sources"

# ── marketing-skills ──────────────────────────────────────────────────────────

log_section "marketing-skills"
echo -e "  ${YELLOW}34 skills: copywriting, SEO, CRO, paid-ads, analytics + 60 tool integrations${NC}"

if ask_yes_no "marketing-skills" "Install marketing-skills?"; then
    MARKETING_CACHE="$CACHE_DIR/marketingskills"
    clone_or_pull "coreyhaines31/marketingskills" "$MARKETING_CACHE"

    if [ -d "$MARKETING_CACHE/skills" ]; then
        for skill_dir in "$MARKETING_CACHE/skills"/*/; do
            [ -d "$skill_dir" ] || continue
            [ -f "$skill_dir/SKILL.md" ] || continue
            install_skill_folder "${skill_dir%/}"
        done
    fi

    if [ -d "$MARKETING_CACHE/_marketing-tools" ]; then
        safe_cp_dir "$MARKETING_CACHE/_marketing-tools" "$CLAUDE_DIR/skills"
        log_ok "Extras: _marketing-tools"
    fi
else
    log_skip "Skipping marketing-skills"
fi

# ── bmad ──────────────────────────────────────────────────────────────────────

log_section "bmad"
echo -e "  ${YELLOW}Agile PM: *pm, *architect, *dev, *qa agents + 35 workflows${NC}"

if ask_yes_no "bmad" "Install BMAD Method?"; then
    log_ok "Running: npx bmad-method install"
    if ! $DRY_RUN; then
        npx bmad-method install || log_warn "BMAD install failed — run manually: npx bmad-method install"
    else
        log_dry "npx bmad-method install"
    fi
else
    log_skip "Skipping bmad"
fi

# ── n8n ───────────────────────────────────────────────────────────────────────

log_section "n8n"
echo -e "  ${YELLOW}Debug workflows, sync, dev manager scripts${NC}"

if ask_yes_no "n8n" "Install n8n skills and configure MCP?"; then
    N8N_LOCAL="$CUSTOM_DIR/integrations/n8n"
    if [ -d "$N8N_LOCAL" ]; then
        # Folder-format skills
        for skill_dir in "$N8N_LOCAL"/*/; do
            [ -d "$skill_dir" ] || continue
            [ -f "$skill_dir/SKILL.md" ] || continue
            install_skill_folder "${skill_dir%/}"
        done
        # Flat skills
        for skill_file in "$N8N_LOCAL/"*.md; do
            [ -f "$skill_file" ] || continue
            install_skill_flat "$skill_file"
        done
    else
        log_warn "n8n local skills not found at $N8N_LOCAL"
    fi

    # Prompt for n8n MCP details (skip if --update or --no-interactive)
    if ! $DRY_RUN && ! $NO_INTERACTIVE && ! $DO_UPDATE; then
        echo ""
        printf "  %b" "${YELLOW}?${NC} n8n MCP server URL (leave blank to skip): "
        read -r N8N_MCP_URL
        if [ -n "${N8N_MCP_URL:-}" ]; then
            save_env_mcp "N8N_MCP_URL" "$N8N_MCP_URL"
            printf "  %b" "${YELLOW}?${NC} n8n API key (leave blank if not required): "
            read -r N8N_API_KEY
            if [ -n "${N8N_API_KEY:-}" ]; then
                save_env_mcp "N8N_API_KEY" "$N8N_API_KEY"
            fi
            log_ok "n8n MCP config saved to .env.mcp"
        fi
    fi
else
    log_skip "Skipping n8n"
fi

# ── archon ────────────────────────────────────────────────────────────────────

log_section "archon"
echo -e "  ${YELLOW}AI agent builder framework — clone only, requires manual setup${NC}"

if ask_yes_no "archon" "Clone Archon? (manual setup required)"; then
    ARCHON_CACHE="$CACHE_DIR/Archon"
    clone_or_pull "coleam00/Archon" "$ARCHON_CACHE"
    log_ok "Archon cloned to: $ARCHON_CACHE"
    echo -e "  ${CYAN}See: $ARCHON_CACHE/README.md for setup instructions${NC}"
else
    log_skip "Skipping archon"
fi

# ═════════════════════════════════════════════════════════════════════════════
# PHASE 3 — CUSTOM OVERRIDES (always last, always wins)
# ═════════════════════════════════════════════════════════════════════════════

log_header "Phase 3 — Custom Overrides"

# Custom skills
if [ -d "$CUSTOM_DIR/skills" ]; then
    for item in "$CUSTOM_DIR/skills"/*; do
        [ -e "$item" ] || continue
        [ "$(basename "$item")" = ".gitkeep" ] && continue

        if [ -d "$item" ] && [ -f "$item/SKILL.md" ]; then
            safe_cp_dir "$item" "$CLAUDE_DIR/skills"
            log_ok "Custom skill: $(basename "$item")"
            CUSTOM_COUNT=$((CUSTOM_COUNT + 1))
        elif [ -f "$item" ] && [[ "$item" == *.md ]]; then
            filename=$(basename "$item")
            [[ "$filename" == _* ]] && continue
            skill_name="${filename%.md}"
            safe_mkdir "$CLAUDE_DIR/skills/$skill_name"
            safe_cp_file "$item" "$CLAUDE_DIR/skills/$skill_name/SKILL.md"
            log_ok "Custom skill (converted): $skill_name"
            CUSTOM_COUNT=$((CUSTOM_COUNT + 1))
        fi
    done
fi

# Custom commands
if [ -d "$CUSTOM_DIR/commands" ]; then
    for cmd_file in "$CUSTOM_DIR/commands/"*.md; do
        [ -f "$cmd_file" ] || continue
        safe_cp_file "$cmd_file" "$CLAUDE_DIR/commands/"
        log_ok "Custom command: $(basename "$cmd_file" .md)"
        CUSTOM_COUNT=$((CUSTOM_COUNT + 1))
    done
fi

# Custom hooks
if [ -d "$CUSTOM_DIR/hooks" ]; then
    for hook_file in "$CUSTOM_DIR/hooks/"*; do
        [ -f "$hook_file" ] || continue
        [ "$(basename "$hook_file")" = ".gitkeep" ] && continue
        safe_cp_file "$hook_file" "$CLAUDE_DIR/hooks/"
        if ! $DRY_RUN; then
            chmod +x "$CLAUDE_DIR/hooks/$(basename "$hook_file")" 2>/dev/null || true
        fi
        log_ok "Custom hook: $(basename "$hook_file")"
        CUSTOM_COUNT=$((CUSTOM_COUNT + 1))
    done
fi

if [ "$CUSTOM_COUNT" -eq 0 ]; then
    log_skip "No custom overrides found"
fi

# ═════════════════════════════════════════════════════════════════════════════
# PHASE 4 — MCP SERVERS
# ═════════════════════════════════════════════════════════════════════════════

log_header "Phase 4 — MCP Servers"

if $CLAUDE_CLI_MISSING; then
    log_warn "claude CLI not found — skipping MCP phase"
else

    # ── Core (no key required) ────────────────────────────────────────────────

    log_section "Core MCP servers"

    mcp_add "context7" \
        "context7" -s user -- npx -y @upstash/context7-mcp

    mcp_add "sequential-thinking" \
        "sequential-thinking" -s user -- npx -y @modelcontextprotocol/server-sequential-thinking

    # shadcn uses HTTP transport — handled manually to avoid flag ordering issues
    if mcp_is_registered "shadcn"; then
        log_skip "MCP already registered: shadcn"
    else
        log_ok "Adding MCP: shadcn"
        if ! $DRY_RUN; then
            claude mcp add --transport http shadcn -s user https://www.shadcn.io/api/mcp \
                || log_warn "Failed to add MCP: shadcn"
        else
            log_dry "claude mcp add --transport http shadcn -s user https://www.shadcn.io/api/mcp"
        fi
        MCP_COUNT=$((MCP_COUNT + 1))
    fi

    # ── Auto-detect: CodeGraphContext ─────────────────────────────────────────

    log_section "Auto-detect MCP servers"

    if command -v cgc &>/dev/null; then
        mcp_add "CodeGraphContext" \
            "CodeGraphContext" -s user -- cgc mcp start
    else
        log_skip "CodeGraphContext — cgc CLI not found (install cgc to enable)"
    fi

    # ── Key-required MCP servers ──────────────────────────────────────────────

    log_section "MCP servers requiring API keys"

    # firecrawl — try env.mcp first, then prompt
    if [ -z "${FIRECRAWL_API_KEY:-}" ] && ! $NO_INTERACTIVE && ! $DO_UPDATE && ! $DRY_RUN; then
        printf "  %b" "${YELLOW}?${NC} FIRECRAWL_API_KEY (leave blank to skip firecrawl): "
        read -r FIRECRAWL_API_KEY
        if [ -n "${FIRECRAWL_API_KEY:-}" ]; then
            save_env_mcp "FIRECRAWL_API_KEY" "$FIRECRAWL_API_KEY"
            export FIRECRAWL_API_KEY
        fi
    fi

    if [ -n "${FIRECRAWL_API_KEY:-}" ]; then
        if mcp_is_registered "firecrawl"; then
            log_skip "MCP already registered: firecrawl"
        else
            log_ok "Adding MCP: firecrawl"
            if ! $DRY_RUN; then
                claude mcp add firecrawl -s user \
                    -e FIRECRAWL_API_KEY="${FIRECRAWL_API_KEY}" \
                    -- npx -y firecrawl-mcp \
                    || log_warn "Failed to add MCP: firecrawl"
            else
                log_dry "claude mcp add firecrawl -s user -e FIRECRAWL_API_KEY=*** -- npx -y firecrawl-mcp"
            fi
            MCP_COUNT=$((MCP_COUNT + 1))
        fi
    else
        log_skip "firecrawl — no API key (set FIRECRAWL_API_KEY in .env.mcp to enable)"
    fi

fi # end CLAUDE_CLI_MISSING

# ═════════════════════════════════════════════════════════════════════════════
# PHASE 5 — SUMMARY
# ═════════════════════════════════════════════════════════════════════════════

log_header "Summary"

echo ""
echo -e "  ${GREEN}Skills installed:${NC}    $SKILL_COUNT"
echo -e "  ${GREEN}Commands installed:${NC}  $COMMAND_COUNT"
echo -e "  ${GREEN}Hooks installed:${NC}     $HOOK_COUNT"
echo -e "  ${GREEN}Custom overrides:${NC}    $CUSTOM_COUNT"
echo -e "  ${GREEN}MCP servers added:${NC}   $MCP_COUNT"
echo ""

if $DRY_RUN; then
    echo -e "  ${YELLOW}Dry run complete — no files were modified.${NC}"
else
    echo -e "  ${GREEN}Installation complete!${NC}"
    echo -e "  Files installed to: ${CYAN}$CLAUDE_DIR${NC}"
    [ -f "$CHOICES_FILE" ] && echo -e "  Choices saved to:   ${CYAN}$CHOICES_FILE${NC}"
    [ -f "$ENV_MCP_FILE" ] && echo -e "  MCP env saved to:   ${CYAN}$ENV_MCP_FILE${NC}"
fi
echo ""
