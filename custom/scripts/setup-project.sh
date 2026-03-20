#!/usr/bin/env bash

# Claude Code Start - Project Setup Script
# Initializes a new project with CLAUDE.md, state tracking, session management,
# and optional n8n/BMAD support.

set -euo pipefail

# ============================================================================
# Colors and helpers
# ============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

print_color() {
    printf "${1}${2}${NC}\n"
}

print_header() {
    echo ""
    print_color "$CYAN" "================================================================"
    print_color "$CYAN" "  $1"
    print_color "$CYAN" "================================================================"
    echo ""
}

command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Get the directory where this script lives (claude-code-start root)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(pwd)"
TODAY="$(date +%Y-%m-%d)"

# ============================================================================
# Parse arguments
# ============================================================================

USE_DEFAULTS=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --defaults)
            USE_DEFAULTS=true
            shift
            ;;
        --help|-h)
            echo "Usage: setup-project.sh [OPTIONS]"
            echo ""
            echo "Initializes a new project with Claude Code configuration."
            echo "Run this script inside your project directory."
            echo ""
            echo "Options:"
            echo "  --defaults    Non-interactive mode, use all defaults"
            echo "  --help, -h    Show this help message"
            exit 0
            ;;
        *)
            print_color "$RED" "Unknown option: $1"
            echo "Use --help for usage information."
            exit 1
            ;;
    esac
done

# ============================================================================
# Interactive prompts (or defaults)
# ============================================================================

print_header "Claude Code Start - Project Setup"

DEFAULT_PROJECT_NAME="$(basename "$PROJECT_DIR")"

if [ "$USE_DEFAULTS" = true ]; then
    PROJECT_NAME="$DEFAULT_PROJECT_NAME"
    TECH_STACK="general"
    PERSONALITY="professional"
    PERSONALITY_DESC="Direct and business-like. Clear communication without fluff."
    ENABLE_BMAD="n"
    ENABLE_N8N="n"
    N8N_URL=""
    ENABLE_INTEGRATIONS="n"
else
    # Project name
    echo "Project name?"
    read -rp "[$DEFAULT_PROJECT_NAME]: " PROJECT_NAME
    if [ -z "$PROJECT_NAME" ]; then
        PROJECT_NAME="$DEFAULT_PROJECT_NAME"
    fi

    # Tech stack
    echo ""
    echo "Tech stack?"
    echo "  1) Next.js"
    echo "  2) FastAPI"
    echo "  3) Flutter"
    echo "  4) React + Node"
    echo "  5) Python"
    echo "  6) General / Other"
    read -rp "Choose [1-6, default 6]: " STACK_CHOICE

    case "$STACK_CHOICE" in
        1) TECH_STACK="nextjs" ;;
        2) TECH_STACK="fastapi" ;;
        3) TECH_STACK="flutter" ;;
        4) TECH_STACK="react-node" ;;
        5) TECH_STACK="python" ;;
        *) TECH_STACK="general" ;;
    esac

    # Personality
    echo ""
    echo "Claude personality?"
    echo "  1) Professional - Clear, direct, business-like"
    echo "  2) Casual - Friendly, relaxed, conversational"
    echo "  3) Sarcastic - Dry wit, sardonic humor"
    read -rp "Choose [1/2/3, default 1]: " PERS_CHOICE

    case "$PERS_CHOICE" in
        2)
            PERSONALITY="casual"
            PERSONALITY_DESC="Friendly and conversational. Like talking to a helpful colleague."
            ;;
        3)
            PERSONALITY="sarcastic"
            PERSONALITY_DESC="Dry humor, mild existential commentary, competent pessimism. Gets things done, but wants you to know it's not thrilled about it."
            ;;
        *)
            PERSONALITY="professional"
            PERSONALITY_DESC="Direct and business-like. Clear communication without fluff."
            ;;
    esac

    # BMAD
    echo ""
    read -rp "Enable BMAD method? [y/N]: " ENABLE_BMAD
    ENABLE_BMAD="${ENABLE_BMAD:-n}"

    # n8n
    echo ""
    read -rp "Enable n8n integration? [y/N]: " ENABLE_N8N
    ENABLE_N8N="${ENABLE_N8N:-n}"
    N8N_URL=""
    if [[ "$ENABLE_N8N" =~ ^[Yy]$ ]]; then
        read -rp "n8n instance URL (e.g., https://n8n.example.com): " N8N_URL
    fi

    # Integrations
    echo ""
    read -rp "Enable integrations? [y/N]: " ENABLE_INTEGRATIONS
    ENABLE_INTEGRATIONS="${ENABLE_INTEGRATIONS:-n}"
fi

print_color "$GREEN" "Project: $PROJECT_NAME"
print_color "$GREEN" "Stack:   $TECH_STACK"
print_color "$GREEN" "Style:   $PERSONALITY"

# ============================================================================
# Track created files for summary
# ============================================================================

CREATED_FILES=()

created() {
    CREATED_FILES+=("$1")
    print_color "$GREEN" "  Created: $1"
}

skipped() {
    print_color "$YELLOW" "  Skipped: $1 (already exists)"
}

# ============================================================================
# Generate CLAUDE.md
# ============================================================================

print_header "Generating project files"

TEMPLATE_FILE="$SCRIPT_DIR/custom/templates/CLAUDE.md"

if [ -f "$TEMPLATE_FILE" ]; then
    if [ -f "$PROJECT_DIR/CLAUDE.md" ]; then
        skipped "CLAUDE.md"
    else
        # Use template - substitute variables safely with awk (no sed injection risk)
        awk \
            -v project_name="$PROJECT_NAME" \
            -v tech_stack="$TECH_STACK" \
            -v personality="$PERSONALITY" \
            -v personality_desc="$PERSONALITY_DESC" \
            -v today="$TODAY" \
            '{
                gsub(/\{\{PROJECT_NAME\}\}/, project_name)
                gsub(/\{\{TECH_STACK\}\}/, tech_stack)
                gsub(/\{\{PERSONALITY\}\}/, personality)
                gsub(/\{\{PERSONALITY_DESC\}\}/, personality_desc)
                gsub(/\{\{DATE\}\}/, today)
                print
            }' "$TEMPLATE_FILE" > "$PROJECT_DIR/CLAUDE.md"
        created "CLAUDE.md (from template)"
    fi
else
    # Generate inline CLAUDE.md
    if [ -f "$PROJECT_DIR/CLAUDE.md" ]; then
        skipped "CLAUDE.md"
    else
        cat > "$PROJECT_DIR/CLAUDE.md" << CLAUDE_EOF
# $PROJECT_NAME

## Project Info

- **Project:** $PROJECT_NAME
- **Tech Stack:** $TECH_STACK
- **Created:** $TODAY

## Claude Behavior

### Personality
$PERSONALITY_DESC

### Guidelines
- Be direct, avoid filler phrases
- Keep tone $PERSONALITY
- Focus on working code over lengthy explanations
- Read files before modifying them
- Run tests after changes

## Tech Stack: $TECH_STACK

[Add stack-specific conventions, patterns, and architecture decisions here]

## Project Structure

[Document your project structure as it evolves]

## Session Management

- Use \`/start\` to begin a MARVIN session (loads context, gives briefing)
- Use \`/end\` to save session state (logs to \`sessions/\`)
- Use \`/update\` for quick checkpoints
- Check \`state/current.md\` for priorities
- Check \`state/goals.md\` for project goals
- Log decisions in \`_project_specs/decisions.md\`

---

*Last updated: $TODAY*
CLAUDE_EOF
        created "CLAUDE.md"
    fi
fi

# ============================================================================
# Create MARVIN sessions/ directory (used by /start and /end commands)
# ============================================================================

mkdir -p "$PROJECT_DIR/sessions"
if [ ! -f "$PROJECT_DIR/sessions/.gitkeep" ]; then
    touch "$PROJECT_DIR/sessions/.gitkeep"
    created "sessions/.gitkeep"
fi

# ============================================================================
# Create MARVIN content/ directory (used by content-shipped skill)
# ============================================================================

mkdir -p "$PROJECT_DIR/content"
if [ ! -f "$PROJECT_DIR/content/log.md" ]; then
    cat > "$PROJECT_DIR/content/log.md" << CONTENT_EOF
# Content Log

All shipped content, tracked for review against goals.

---

## $(date +%Y)-$(date +%m)

*Add entries as you ship content*

---

**Format:**
\`\`\`
### YYYY-MM-DD
- **[TYPE]** "Title"
  - URL: {link}
  - Goal: {Monthly target 1/X, etc.}
  - Notes: {optional}
\`\`\`

**Types:** VIDEO, ARTICLE, POST, EVENT, PODCAST, CODE, OTHER
CONTENT_EOF
    created "content/log.md"
else
    skipped "content/log.md"
fi

# ============================================================================
# Create .marvin/ directory (integrations, onboarding)
# ============================================================================

MARVIN_UPSTREAM="$SCRIPT_DIR/upstream/marvin-template/.marvin"
if [ -d "$MARVIN_UPSTREAM" ]; then
    if [ ! -d "$PROJECT_DIR/.marvin" ]; then
        cp -r "$MARVIN_UPSTREAM" "$PROJECT_DIR/.marvin"
        created ".marvin/ (integrations, setup, onboarding)"
    else
        skipped ".marvin/"
    fi
else
    mkdir -p "$PROJECT_DIR/.marvin"
    created ".marvin/ (empty — upstream template not found)"
fi

# ============================================================================
# Create .env.example from MARVIN template
# ============================================================================

MARVIN_ENV="$SCRIPT_DIR/upstream/marvin-template/.env.example"
if [ ! -f "$PROJECT_DIR/.env.example" ]; then
    if [ -f "$MARVIN_ENV" ]; then
        cp "$MARVIN_ENV" "$PROJECT_DIR/.env.example"
        created ".env.example (from MARVIN template)"
    fi
else
    skipped ".env.example"
fi

# ============================================================================
# Create _project_specs/ structure (sprint tracking, decisions)
# ============================================================================

# sprint-status.yaml
mkdir -p "$PROJECT_DIR/_project_specs"
if [ ! -f "$PROJECT_DIR/_project_specs/sprint-status.yaml" ]; then
    cat > "$PROJECT_DIR/_project_specs/sprint-status.yaml" << 'YAML_EOF'
# Sprint Status
# Updated automatically during sprint reviews

current_sprint:
  name: ""
  start_date: ""
  end_date: ""
  goals: []
  status: "not_started"

tasks:
  backlog: []
  in_progress: []
  done: []

notes: ""
YAML_EOF
    created "_project_specs/sprint-status.yaml"
else
    skipped "_project_specs/sprint-status.yaml"
fi

# decisions.md
if [ ! -f "$PROJECT_DIR/_project_specs/decisions.md" ]; then
    cat > "$PROJECT_DIR/_project_specs/decisions.md" << 'DECISIONS_EOF'
# Decisions Log

Record of architectural and design decisions.

| Date | Decision | Rationale | Status |
|------|----------|-----------|--------|
| | | | |
DECISIONS_EOF
    created "_project_specs/decisions.md"
else
    skipped "_project_specs/decisions.md"
fi

# ============================================================================
# Create reports/ directory (used by /report command)
# ============================================================================

mkdir -p "$PROJECT_DIR/reports"
if [ ! -f "$PROJECT_DIR/reports/.gitkeep" ]; then
    touch "$PROJECT_DIR/reports/.gitkeep"
    created "reports/.gitkeep"
fi

# ============================================================================
# Create state/ directory (from marvin model)
# ============================================================================

mkdir -p "$PROJECT_DIR/state"

# state/goals.md (MARVIN format)
if [ ! -f "$PROJECT_DIR/state/goals.md" ]; then
    cat > "$PROJECT_DIR/state/goals.md" << GOALS_EOF
# Goals

Last updated: $TODAY

---

## Work Goals

Goals related to your job - KPIs, projects, professional development, team goals.

- [Define your project goals here]

---

## Personal Goals

Goals for life outside work - health, hobbies, relationships, personal growth.

- [Define your personal goals here]

---

## Tracking

| Goal | Type | Status | Notes |
|------|------|--------|-------|
| Complete MARVIN setup | - | In progress | |

---

*Tell MARVIN about your goals during setup, and they'll appear here. You can update these anytime - just say "let's update my goals."*
GOALS_EOF
    created "state/goals.md"
else
    skipped "state/goals.md"
fi

# state/current.md (MARVIN format)
if [ ! -f "$PROJECT_DIR/state/current.md" ]; then
    cat > "$PROJECT_DIR/state/current.md" << CURRENT_EOF
# Current State

Last updated: $TODAY

## Active Priorities

1. Complete MARVIN setup
2. [Your priorities will go here]

## Open Threads

- None yet

## Recent Context

- Project initialized with claude-code-start

---

*This file is updated by MARVIN at the end of each session.*
CURRENT_EOF
    created "state/current.md"
else
    skipped "state/current.md"
fi

# state/todos.md (MARVIN format with Follow-ups)
if [ ! -f "$PROJECT_DIR/state/todos.md" ]; then
    cat > "$PROJECT_DIR/state/todos.md" << TODOS_EOF
# Todos

Persistent task list that carries across MARVIN sessions.

**Last updated**: $TODAY

---

## Active

| Task | Added | Context |
|------|-------|---------|
| | | |

---

## Completed

| Task | Completed | Notes |
|------|-----------|-------|
| *None yet* | | |

---

## Follow-ups

| Item | Review Date | Notes |
|------|-------------|-------|
| | | |

---

*This file is updated by MARVIN at session start (load) and session end (save).*
TODOS_EOF
    created "state/todos.md"
else
    skipped "state/todos.md"
fi

# ============================================================================
# Create .claude/settings.local.json
# ============================================================================

mkdir -p "$PROJECT_DIR/.claude"
if [ ! -f "$PROJECT_DIR/.claude/settings.local.json" ]; then
    echo '{}' > "$PROJECT_DIR/.claude/settings.local.json"
    created ".claude/settings.local.json"
else
    skipped ".claude/settings.local.json"
fi

# ============================================================================
# Optional: BMAD
# ============================================================================

if [[ "$ENABLE_BMAD" =~ ^[Yy]$ ]]; then
    print_header "Installing BMAD Method"
    if command_exists npx; then
        npx bmad-method install || {
            print_color "$YELLOW" "BMAD install failed. You can try manually: npx bmad-method install"
        }
    else
        print_color "$YELLOW" "npx not found. Install Node.js, then run: npx bmad-method install"
    fi
fi

# ============================================================================
# Optional: n8n
# ============================================================================

if [[ "$ENABLE_N8N" =~ ^[Yy]$ ]]; then
    print_header "Setting up n8n integration"

    mkdir -p "$PROJECT_DIR/.n8n"

    # n8n config (use jq for safe JSON construction)
    jq -n --arg url "$N8N_URL" --arg date "$TODAY" \
        '{n8n_url: $url, created: $date}' > "$PROJECT_DIR/.n8n/config.json"
    created ".n8n/config.json"

    # n8n helper script
    cat > "$PROJECT_DIR/.n8n/trigger-workflow.sh" << 'N8N_SCRIPT_EOF'
#!/usr/bin/env bash
# Trigger an n8n workflow via webhook
# Usage: ./trigger-workflow.sh <webhook-path> [json-payload]

CONFIG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
N8N_URL=$(jq -r '.n8n_url' "$CONFIG_DIR/config.json")

if [ -z "$1" ]; then
    echo "Usage: $0 <webhook-path> [json-payload]"
    exit 1
fi

WEBHOOK_PATH="$1"
PAYLOAD="${2:-{}}"

curl -s -X POST "$N8N_URL/webhook/$WEBHOOK_PATH" \
    -H "Content-Type: application/json" \
    -d "$PAYLOAD"
N8N_SCRIPT_EOF
    chmod +x "$PROJECT_DIR/.n8n/trigger-workflow.sh"
    created ".n8n/trigger-workflow.sh"

    print_color "$GREEN" "n8n configured for: $N8N_URL"
fi

# ============================================================================
# Optional: Integrations
# ============================================================================

if [[ "$ENABLE_INTEGRATIONS" =~ ^[Yy]$ ]]; then
    print_header "Available Integrations"

    echo "The following integrations are available:"
    echo ""
    echo "  - Google Workspace (Gmail, Calendar, Drive)"
    echo "  - Slack (messaging, channels)"
    echo "  - Notion (pages, databases)"
    echo "  - Atlassian (Jira, Confluence)"
    echo "  - Linear (issues, projects)"
    echo "  - Microsoft 365 (Outlook, Calendar, Teams)"
    echo "  - Telegram"
    echo ""
    echo "To set up an integration, ask Claude: \"Help me connect to [service]\""
    echo ""

    # Check for integration setup scripts in the source
    INTEGRATION_DIR="$SCRIPT_DIR/integrations"
    if [ -d "$INTEGRATION_DIR" ] && [ "$(ls -A "$INTEGRATION_DIR" 2>/dev/null | grep -v .gitkeep)" ]; then
        echo "Project-specific integrations found in: $INTEGRATION_DIR"
    fi
fi

# ============================================================================
# Git init
# ============================================================================

print_header "Git setup"

if [ ! -d "$PROJECT_DIR/.git" ]; then
    git init "$PROJECT_DIR"
    print_color "$GREEN" "Git repository initialized"
else
    print_color "$YELLOW" "Git repository already exists"
fi

# ============================================================================
# Summary
# ============================================================================

print_header "Setup Complete!"

echo "Project '$PROJECT_NAME' has been set up."
echo ""

if [ ${#CREATED_FILES[@]} -gt 0 ]; then
    echo "Files created:"
    for f in "${CREATED_FILES[@]}"; do
        print_color "$GREEN" "  $f"
    done
else
    echo "No new files were created (all already existed)."
fi

echo ""

if [[ "$ENABLE_BMAD" =~ ^[Yy]$ ]]; then
    print_color "$YELLOW" "BMAD Note: If BMAD didn't install (interactive TUI), run manually:"
    print_color "$YELLOW" "  cd \"$PROJECT_DIR\" && npx bmad-method install"
    echo ""
fi

if [[ "$ENABLE_N8N" =~ ^[Yy]$ ]]; then
    print_color "$GREEN" "n8n configured at: $N8N_URL"
    echo ""
fi

print_header "Next: Start MARVIN Onboarding"

print_color "$CYAN" "MARVIN is your AI Chief of Staff. To complete setup:"
echo ""
echo "  1. cd \"$PROJECT_DIR\""
echo "  2. Run 'claude'"
echo "  3. Type '/start' — MARVIN will detect fresh setup and run onboarding"
echo ""
print_color "$CYAN" "MARVIN will ask about your goals, communication style,"
print_color "$CYAN" "and optionally connect integrations (Slack, Jira, etc.)"
echo ""
