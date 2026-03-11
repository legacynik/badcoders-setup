#!/usr/bin/env bash

# Claude Code Start - Unified Installer
# Merges skills, commands, hooks from all sources into ~/.claude/
# Priority: upstream/claude-bootstrap -> upstream/marvin-template -> custom/ (custom wins)

set -euo pipefail

# ── Configuration ──────────────────────────────────────────────────────────────

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="$HOME/.claude"

BOOTSTRAP_DIR="$SCRIPT_DIR/upstream/claude-bootstrap"
MARVIN_DIR="$SCRIPT_DIR/upstream/marvin-template"
CUSTOM_DIR="$SCRIPT_DIR/custom"
INTEGRATIONS_DIR="$SCRIPT_DIR/integrations"

DRY_RUN=false
NO_INTERACTIVE=false

# Counters
SKILL_COUNT=0
COMMAND_COUNT=0
HOOK_COUNT=0

# ── Parse arguments ───────────────────────────────────────────────────────────

for arg in "$@"; do
    case "$arg" in
        --dry-run)
            DRY_RUN=true
            ;;
        --no-interactive)
            NO_INTERACTIVE=true
            ;;
        --help|-h)
            echo "Usage: ./install.sh [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --dry-run         Show what would be installed without copying"
            echo "  --no-interactive  Skip prompts, install everything"
            echo "  -h, --help        Show this help message"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg"
            echo "Run ./install.sh --help for usage"
            exit 1
            ;;
    esac
done

# ── Helper functions ──────────────────────────────────────────────────────────

log() {
    echo "$1"
}

log_action() {
    if $DRY_RUN; then
        echo "  [dry-run] $1"
    else
        echo "  $1"
    fi
}

copy_file() {
    local src="$1"
    local dest="$2"
    if $DRY_RUN; then
        log_action "Would copy: $(basename "$src") -> $dest"
    else
        cp "$src" "$dest"
    fi
}

copy_dir() {
    local src="$1"
    local dest="$2"
    local dir_name
    dir_name=$(basename "$src")
    if $DRY_RUN; then
        log_action "Would copy dir: $dir_name -> $dest"
    else
        # Remove existing to ensure clean copy (no stale files from previous installs)
        rm -rf "$dest/$dir_name"
        cp -r "$src" "$dest"
    fi
}

make_dir() {
    local dir="$1"
    if $DRY_RUN; then
        log_action "Would create: $dir"
    else
        mkdir -p "$dir"
    fi
}

ask_yes_no() {
    local prompt="$1"
    local default="${2:-N}"

    if $NO_INTERACTIVE; then
        return 0  # yes to everything
    fi

    if $DRY_RUN; then
        log_action "Would ask: $prompt"
        return 1  # skip in dry-run
    fi

    printf "%s " "$prompt"
    read -r answer
    # Use default if empty input
    if [ -z "$answer" ]; then
        answer="$default"
    fi
    case "$answer" in
        [yY]|[yY][eE][sS]) return 0 ;;
        *) return 1 ;;
    esac
}

# ── Preflight checks ─────────────────────────────────────────────────────────

if [ ! -d "$BOOTSTRAP_DIR" ]; then
    echo "Error: upstream/claude-bootstrap not found."
    echo "Run the repo initialization first (setup or git submodule update)."
    exit 1
fi

if [ ! -d "$MARVIN_DIR" ]; then
    echo "Error: upstream/marvin-template not found."
    echo "Run the repo initialization first (setup or git submodule update)."
    exit 1
fi

# ── Start installation ───────────────────────────────────────────────────────

echo ""
echo "================================================================"
echo "  Claude Code Start - Unified Installer"
echo "================================================================"
echo ""

if $DRY_RUN; then
    echo "[DRY RUN MODE - no files will be modified]"
    echo ""
fi

# ── 1. Create directory structure ─────────────────────────────────────────────

log "Creating directory structure..."
make_dir "$CLAUDE_DIR/skills"
make_dir "$CLAUDE_DIR/commands"
make_dir "$CLAUDE_DIR/hooks"
make_dir "$CLAUDE_DIR/plugins"
echo ""

# ── 2. Install skills from claude-bootstrap (folder/SKILL.md format) ─────────

log "Installing skills from claude-bootstrap..."
if [ -d "$BOOTSTRAP_DIR/skills" ]; then
    for skill_dir in "$BOOTSTRAP_DIR/skills"/*/; do
        if [ -d "$skill_dir" ] && [ -f "$skill_dir/SKILL.md" ]; then
            skill_name=$(basename "$skill_dir")
            copy_dir "${skill_dir%/}" "$CLAUDE_DIR/skills/"
            log_action "Skill: $skill_name"
            SKILL_COUNT=$((SKILL_COUNT + 1))
        fi
    done
fi
echo ""

# ── 3. Install skills from marvin-template ────────────────────────────────────
# Marvin has skills in two locations:
#   .claude/skills/*.md  (flat files -> convert to folder/SKILL.md)
#   skills/*/SKILL.md    (already in folder format)

log "Installing skills from marvin-template..."

# 3a. Convert flat .md skills from .claude/skills/ to folder/SKILL.md format
if [ -d "$MARVIN_DIR/.claude/skills" ]; then
    for skill_file in "$MARVIN_DIR/.claude/skills/"*.md; do
        [ -f "$skill_file" ] || continue
        filename=$(basename "$skill_file")
        # Skip template files
        [[ "$filename" == _* ]] && continue
        skill_name="${filename%.md}"
        make_dir "$CLAUDE_DIR/skills/$skill_name"
        copy_file "$skill_file" "$CLAUDE_DIR/skills/$skill_name/SKILL.md"
        log_action "Skill (converted): $skill_name"
        SKILL_COUNT=$((SKILL_COUNT + 1))
    done
fi

# 3b. Copy folder-format skills from skills/
if [ -d "$MARVIN_DIR/skills" ]; then
    for skill_dir in "$MARVIN_DIR/skills"/*/; do
        if [ -d "$skill_dir" ] && [ -f "$skill_dir/SKILL.md" ]; then
            skill_name=$(basename "$skill_dir")
            copy_dir "${skill_dir%/}" "$CLAUDE_DIR/skills/"
            log_action "Skill: $skill_name"
            SKILL_COUNT=$((SKILL_COUNT + 1))
        fi
    done
fi
echo ""

# ── 4. Install commands from claude-bootstrap ─────────────────────────────────

log "Installing commands from claude-bootstrap..."
if [ -d "$BOOTSTRAP_DIR/commands" ]; then
    for cmd_file in "$BOOTSTRAP_DIR/commands/"*.md; do
        [ -f "$cmd_file" ] || continue
        copy_file "$cmd_file" "$CLAUDE_DIR/commands/"
        log_action "Command: $(basename "$cmd_file" .md)"
        COMMAND_COUNT=$((COMMAND_COUNT + 1))
    done
fi
echo ""

# ── 5. Install commands from marvin-template ──────────────────────────────────

log "Installing commands from marvin-template..."
if [ -d "$MARVIN_DIR/.claude/commands" ]; then
    for cmd_file in "$MARVIN_DIR/.claude/commands/"*.md; do
        [ -f "$cmd_file" ] || continue
        copy_file "$cmd_file" "$CLAUDE_DIR/commands/"
        log_action "Command: $(basename "$cmd_file" .md)"
        COMMAND_COUNT=$((COMMAND_COUNT + 1))
    done
fi
echo ""

# ── 6. Install hooks from claude-bootstrap ────────────────────────────────────

log "Installing hooks from claude-bootstrap..."
if [ -d "$BOOTSTRAP_DIR/hooks" ]; then
    # Copy top-level hook files
    for hook_file in "$BOOTSTRAP_DIR/hooks/"*; do
        [ -f "$hook_file" ] || continue
        copy_file "$hook_file" "$CLAUDE_DIR/hooks/"
        if ! $DRY_RUN; then
            chmod +x "$CLAUDE_DIR/hooks/$(basename "$hook_file")" 2>/dev/null || true
        fi
        log_action "Hook: $(basename "$hook_file")"
        HOOK_COUNT=$((HOOK_COUNT + 1))
    done
    # Copy hook subdirectories (e.g., workspace/)
    for hook_dir in "$BOOTSTRAP_DIR/hooks"/*/; do
        [ -d "$hook_dir" ] || continue
        dir_name=$(basename "$hook_dir")
        make_dir "$CLAUDE_DIR/hooks/$dir_name"
        for hook_file in "$hook_dir"*; do
            [ -f "$hook_file" ] || continue
            copy_file "$hook_file" "$CLAUDE_DIR/hooks/$dir_name/"
            if ! $DRY_RUN; then
                chmod +x "$CLAUDE_DIR/hooks/$dir_name/$(basename "$hook_file")" 2>/dev/null || true
            fi
            log_action "Hook: $dir_name/$(basename "$hook_file")"
            HOOK_COUNT=$((HOOK_COUNT + 1))
        done
    done
fi
echo ""

# ── 7. Apply custom overrides (custom/ wins) ─────────────────────────────────

log "Applying custom overrides..."
custom_applied=0

# Custom skills
if [ -d "$CUSTOM_DIR/skills" ]; then
    for item in "$CUSTOM_DIR/skills"/*; do
        [ -e "$item" ] || continue
        if [ -d "$item" ]; then
            copy_dir "$item" "$CLAUDE_DIR/skills/"
            log_action "Custom skill override: $(basename "$item")"
            custom_applied=$((custom_applied + 1))
        elif [ -f "$item" ]; then
            # Flat .md file -> convert to folder/SKILL.md
            filename=$(basename "$item")
            skill_name="${filename%.md}"
            make_dir "$CLAUDE_DIR/skills/$skill_name"
            copy_file "$item" "$CLAUDE_DIR/skills/$skill_name/SKILL.md"
            log_action "Custom skill override (converted): $skill_name"
            custom_applied=$((custom_applied + 1))
        fi
    done
fi

# Custom commands
if [ -d "$CUSTOM_DIR/commands" ]; then
    for cmd_file in "$CUSTOM_DIR/commands/"*.md; do
        [ -f "$cmd_file" ] || continue
        copy_file "$cmd_file" "$CLAUDE_DIR/commands/"
        log_action "Custom command override: $(basename "$cmd_file" .md)"
        custom_applied=$((custom_applied + 1))
    done
fi

if [ "$custom_applied" -eq 0 ]; then
    log_action "No custom overrides found"
fi
echo ""

# ── 8. BMAD Method ────────────────────────────────────────────────────────────

if ask_yes_no "Install BMAD Method? (y/N)"; then
    log "Installing BMAD Method..."
    if $DRY_RUN; then
        log_action "Would run: npx bmad-method install"
    else
        npx bmad-method install || echo "  Warning: BMAD installation failed. You can install it later with: npx bmad-method install"
    fi
    echo ""
fi

# ── 9. Integrations ──────────────────────────────────────────────────────────

if ask_yes_no "Configure integrations? (y/N)"; then
    log "Available integrations:"
    if [ -d "$INTEGRATIONS_DIR" ]; then
        integration_found=false
        for item in "$INTEGRATIONS_DIR"/*; do
            [ -e "$item" ] || continue
            [ "$(basename "$item")" = ".gitkeep" ] && continue
            integration_found=true
            echo "  - $(basename "$item")"
        done
        if ! $integration_found; then
            echo "  (no integrations available yet)"
        fi
    else
        echo "  (integrations directory not found)"
    fi
    echo ""
fi

# ── 10. Summary ──────────────────────────────────────────────────────────────

echo ""
echo "================================================================"
if $DRY_RUN; then
    echo "  Dry Run Summary"
else
    echo "  Installation Complete!"
fi
echo "================================================================"
echo ""
echo "  Skills:   $SKILL_COUNT installed"
echo "  Commands: $COMMAND_COUNT installed"
echo "  Hooks:    $HOOK_COUNT installed"
if [ "$custom_applied" -gt 0 ]; then
    echo "  Custom:   $custom_applied overrides applied"
fi
echo ""
if ! $DRY_RUN; then
    echo "  Files installed to: $CLAUDE_DIR"
    echo ""
fi
