#!/usr/bin/env bash
set -euo pipefail

# update.sh - Pull latest changes from all upstream sources
# Usage: ./update.sh [--check]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m'

CHECK_ONLY=false
if [[ "${1:-}" == "--check" ]]; then
    CHECK_ONLY=true
fi

# ── Verify we're in the right repo ──────────────────────────────────────────
if [[ ! -d "upstream" ]]; then
    echo -e "${RED}Error: upstream/ directory not found.${NC}"
    echo "Make sure you're in the claude-code-start repo and that repo-init has been run."
    exit 1
fi

if [[ ! -d ".git" ]]; then
    echo -e "${RED}Error: Not a git repository.${NC}"
    exit 1
fi

# ── Helper: check network connectivity ──────────────────────────────────────
check_network() {
    if ! git ls-remote --exit-code bootstrap &>/dev/null; then
        echo -e "${RED}Error: Cannot reach bootstrap remote. Check your network connection.${NC}"
        return 1
    fi
    if ! git ls-remote --exit-code marvin &>/dev/null; then
        echo -e "${RED}Error: Cannot reach marvin remote. Check your network connection.${NC}"
        return 1
    fi
    return 0
}

# ── Show current versions / dates ───────────────────────────────────────────
echo -e "${BOLD}Current upstream status:${NC}"
echo ""

# claude-bootstrap: last subtree merge date
BOOTSTRAP_DATE=$(git log --oneline --grep="Squashed 'upstream/claude-bootstrap'" -1 --format="%ci" 2>/dev/null || echo "")
if [[ -z "$BOOTSTRAP_DATE" ]]; then
    echo -e "  claude-bootstrap:  ${YELLOW}never synced (initial subtree add only)${NC}"
else
    echo -e "  claude-bootstrap:  last synced ${BLUE}${BOOTSTRAP_DATE}${NC}"
fi

# marvin-template: last subtree merge date
MARVIN_DATE=$(git log --oneline --grep="Squashed 'upstream/marvin-template'" -1 --format="%ci" 2>/dev/null || echo "")
if [[ -z "$MARVIN_DATE" ]]; then
    echo -e "  marvin-template:   ${YELLOW}never synced (initial subtree add only)${NC}"
else
    echo -e "  marvin-template:   last synced ${BLUE}${MARVIN_DATE}${NC}"
fi

# BMAD: installed vs latest
BMAD_INSTALLED=$(npm list bmad-method --depth=0 --json 2>/dev/null | jq -r '.dependencies["bmad-method"].version // "not installed"' 2>/dev/null || echo "not installed")
BMAD_LATEST=$(npm view bmad-method version 2>/dev/null || echo "unknown")
echo -e "  bmad-method:       installed ${BLUE}${BMAD_INSTALLED}${NC} / latest ${GREEN}${BMAD_LATEST}${NC}"

echo ""

# ── Check network before proceeding ─────────────────────────────────────────
if ! check_network; then
    echo -e "${RED}Network check failed. Cannot check for updates.${NC}"
    exit 1
fi

# ── Fetch remotes to check for updates ──────────────────────────────────────
echo -e "${BOLD}Fetching remotes...${NC}"
git fetch bootstrap main 2>/dev/null || { echo -e "${YELLOW}Warning: Could not fetch bootstrap remote.${NC}"; }
git fetch marvin main 2>/dev/null || { echo -e "${YELLOW}Warning: Could not fetch marvin remote.${NC}"; }
echo ""

# ── Show available changes ──────────────────────────────────────────────────
echo -e "${BOLD}Available updates:${NC}"
echo ""

BOOTSTRAP_CHANGES=false
MARVIN_CHANGES=false
BMAD_UPDATE=false

# Check bootstrap changes by doing a dry-run subtree pull
BOOTSTRAP_LOG=$(git log HEAD..bootstrap/main --oneline 2>/dev/null || true)
if [[ -n "$BOOTSTRAP_LOG" ]]; then
    BOOTSTRAP_CHANGES=true
    BOOTSTRAP_COUNT=$(echo "$BOOTSTRAP_LOG" | wc -l | tr -d ' ')
    echo -e "  ${GREEN}claude-bootstrap:${NC} ${BOOTSTRAP_COUNT} new commit(s) available"
else
    echo -e "  claude-bootstrap: ${BLUE}up to date${NC}"
fi

# Check marvin changes
MARVIN_LOG=$(git log HEAD..marvin/main --oneline 2>/dev/null || true)
if [[ -n "$MARVIN_LOG" ]]; then
    MARVIN_CHANGES=true
    MARVIN_COUNT=$(echo "$MARVIN_LOG" | wc -l | tr -d ' ')
    echo -e "  ${GREEN}marvin-template:${NC} ${MARVIN_COUNT} new commit(s) available"
else
    echo -e "  marvin-template:  ${BLUE}up to date${NC}"
fi

# Check BMAD
if [[ "$BMAD_INSTALLED" != "$BMAD_LATEST" && "$BMAD_INSTALLED" != "not installed" && "$BMAD_LATEST" != "unknown" ]]; then
    BMAD_UPDATE=true
    echo -e "  ${GREEN}bmad-method:${NC} ${BMAD_INSTALLED} -> ${BMAD_LATEST}"
elif [[ "$BMAD_INSTALLED" == "not installed" ]]; then
    echo -e "  bmad-method:      ${YELLOW}not installed${NC} (latest: ${BMAD_LATEST})"
else
    echo -e "  bmad-method:      ${BLUE}up to date${NC} (${BMAD_INSTALLED})"
fi

echo ""

# If nothing to update
if ! $BOOTSTRAP_CHANGES && ! $MARVIN_CHANGES && ! $BMAD_UPDATE; then
    echo -e "${GREEN}Everything is up to date.${NC}"
    exit 0
fi

# ── Check-only mode stops here ──────────────────────────────────────────────
if $CHECK_ONLY; then
    echo -e "${YELLOW}Run without --check to apply updates.${NC}"
    exit 0
fi

# ── Ask for confirmation ────────────────────────────────────────────────────
echo -e "${BOLD}Ready to pull updates.${NC}"
read -r -p "Continue? [y/N] " response
if [[ ! "$response" =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 0
fi

echo ""

# ── Record starting HEAD for diff summary ───────────────────────────────────
START_HEAD=$(git rev-parse HEAD)

# ── Pull subtrees ───────────────────────────────────────────────────────────
PULL_FAILED=false

if $BOOTSTRAP_CHANGES; then
    echo -e "${BOLD}Pulling claude-bootstrap...${NC}"
    if git subtree pull --prefix=upstream/claude-bootstrap bootstrap main --squash -m "Update upstream/claude-bootstrap from bootstrap/main"; then
        echo -e "${GREEN}claude-bootstrap updated successfully.${NC}"
    else
        echo -e "${RED}Merge conflict while pulling claude-bootstrap.${NC}"
        echo -e "${YELLOW}Please resolve conflicts manually:${NC}"
        echo "  1. Fix conflicted files in upstream/claude-bootstrap/"
        echo "  2. git add the resolved files"
        echo "  3. git commit to complete the merge"
        echo "  4. Re-run ./update.sh to continue with remaining updates"
        PULL_FAILED=true
    fi
    echo ""
fi

if $MARVIN_CHANGES && ! $PULL_FAILED; then
    echo -e "${BOLD}Pulling marvin-template...${NC}"
    if git subtree pull --prefix=upstream/marvin-template marvin main --squash -m "Update upstream/marvin-template from marvin/main"; then
        echo -e "${GREEN}marvin-template updated successfully.${NC}"
    else
        echo -e "${RED}Merge conflict while pulling marvin-template.${NC}"
        echo -e "${YELLOW}Please resolve conflicts manually:${NC}"
        echo "  1. Fix conflicted files in upstream/marvin-template/"
        echo "  2. git add the resolved files"
        echo "  3. git commit to complete the merge"
        echo "  4. Re-run ./update.sh to continue with remaining updates"
        PULL_FAILED=true
    fi
    echo ""
fi

if $PULL_FAILED; then
    echo -e "${RED}Update stopped due to merge conflicts. Resolve them and re-run ./update.sh${NC}"
    exit 1
fi

# ── Show summary of changes ─────────────────────────────────────────────────
echo -e "${BOLD}Summary of changes:${NC}"
git diff --stat "$START_HEAD" 2>/dev/null | sed 's/^/  /' || echo "  (no diff available)"
echo ""

# ── Re-run install.sh ───────────────────────────────────────────────────────
if [[ -f "$SCRIPT_DIR/install.sh" ]]; then
    read -r -p "Re-run install.sh to apply changes? [y/N] " response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        echo ""
        bash "$SCRIPT_DIR/install.sh"
    else
        echo -e "${YELLOW}Skipped install. Run ./install.sh manually when ready.${NC}"
    fi
else
    echo -e "${YELLOW}install.sh not found. Skipping reinstall step.${NC}"
fi

echo ""
echo -e "${GREEN}Update complete.${NC}"
