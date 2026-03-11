# Feature: Update Script for Upstream Sync

## Description
Create update.sh that pulls latest changes from all 3 upstream sources (claude-bootstrap via git subtree, marvin-template via git subtree, BMAD via npm) and reinstalls.

## Acceptance Criteria
1. update.sh runs `git subtree pull` for claude-bootstrap
2. update.sh runs `git subtree pull` for marvin-template
3. update.sh checks latest BMAD version via `npm view bmad-method version` and shows if update available
4. update.sh shows a summary of what changed (new files, modified files)
5. update.sh asks for confirmation before applying
6. update.sh re-runs install.sh after pulling
7. update.sh handles merge conflicts gracefully (warns user, doesn't crash)
8. update.sh can be run with --check flag to only show what's available without pulling

## Test Cases
| # | Test | Input | Expected Output |
|---|------|-------|-----------------|
| 1 | Check mode | ./update.sh --check | Shows available updates without pulling |
| 2 | Full update | ./update.sh | Pulls subtrees, shows diff, asks confirm, reinstalls |
| 3 | No updates | ./update.sh when already up to date | "Already up to date" message |
| 4 | BMAD check | ./update.sh | Shows current vs latest BMAD version |

## Dependencies
- repo-init (needs subtrees set up)
- install-script (re-runs install after update)

## Files
- update.sh
