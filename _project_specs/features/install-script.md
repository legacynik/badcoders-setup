# Feature: Unified Install Script

## Description
Create install.sh that merges skills, commands, agents, hooks and integrations from all 3 sources into ~/.claude/. Priority order: upstream/claude-bootstrap -> upstream/marvin-template -> custom/ (custom wins).

## Acceptance Criteria
1. install.sh copies all skills from upstream/claude-bootstrap/skills/ to ~/.claude/skills/ (folder/SKILL.md format)
2. install.sh converts and copies marvin skills from upstream/marvin-template/.claude/skills/ to ~/.claude/skills/ (converting flat .md to folder/SKILL.md format)
3. install.sh copies commands from both upstreams to ~/.claude/commands/
4. install.sh applies custom/ overrides last (custom always wins)
5. install.sh asks "Install BMAD?" and if yes runs `npx bmad-method install`
6. install.sh asks "Configure integrations?" and if yes lists available integrations from integrations/
7. install.sh copies hooks from upstream/claude-bootstrap/hooks/ to ~/.claude/hooks/
8. install.sh shows summary of what was installed (counts of skills, commands, hooks)
9. Script is idempotent (safe to run multiple times)

## Test Cases
| # | Test | Input | Expected Output |
|---|------|-------|-----------------|
| 1 | Script runs | ./install.sh --dry-run | Shows what would be installed without copying |
| 2 | Skills installed | ls ~/.claude/skills/ after install | All skills from bootstrap + marvin present |
| 3 | Commands installed | ls ~/.claude/commands/ after install | All commands from both sources present |
| 4 | Custom overrides | Put custom/commands/start.md, run install | ~/.claude/commands/start.md has custom content |
| 5 | Idempotent | Run install twice | No errors, same result |

## Dependencies
- repo-init (needs upstream/ populated)

## Files
- install.sh
