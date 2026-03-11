# Feature: Project Setup Script

## Description
Create setup-project.sh that initializes a new project with the combined capabilities of claude-bootstrap's setup-full-stack.sh and marvin's workspace model. Creates CLAUDE.md, state tracking, session management, and optional n8n/BMAD support.

## Acceptance Criteria
1. setup-project.sh is interactive: asks project name, tech stack, personality, features to enable
2. Generates CLAUDE.md from custom/templates/CLAUDE.md with user answers
3. Creates _project_specs/ structure (sprint-status.yaml, session/, decisions.md)
4. Creates state/ directory (goals.md, current.md, todos.md) from marvin model
5. Optionally runs npx bmad-method install for BMAD support
6. Optionally sets up n8n integration (asks for n8n URL)
7. Optionally configures integrations (Google, Slack, Notion etc)
8. Creates .claude/settings.local.json if needed
9. Initializes git if not already a repo
10. Shows summary of what was created

## Test Cases
| # | Test | Input | Expected Output |
|---|------|-------|-----------------|
| 1 | Basic setup | ./setup-project.sh in empty dir | Creates CLAUDE.md, _project_specs/, state/ |
| 2 | With BMAD | Select BMAD during setup | _bmad/ directory created |
| 3 | Existing project | Run in project with existing files | Doesn't overwrite, adds missing pieces |
| 4 | Non-interactive | ./setup-project.sh --defaults | Uses defaults without prompting |

## Dependencies
- install-script (references install.sh patterns)
- custom-merged-files (uses CLAUDE.md template)

## Files
- setup-project.sh
