# Feature: Custom Merged Commands and Templates

## Description
Create the merged versions of overlapping files in custom/. These files combine the best of claude-bootstrap and marvin where they overlap: /start, /end, /update commands, session-management skill, and CLAUDE.md template.

## Acceptance Criteria
1. custom/commands/start.md merges:
   - Marvin: load context from state/, daily briefing, calendar check
   - Devkit: read _project_specs/session/current-state.md, detect task type, recommend skills/workflow
2. custom/commands/end.md merges:
   - Marvin: summarize session, save to sessions/, update state/current.md
   - Devkit: finalize daily log, update current-state.md, optional git commit
3. custom/commands/update.md merges:
   - Marvin: quick checkpoint save
   - Devkit: save progress to daily log
4. custom/commands/help.md shows ALL available commands from all 3 sources organized by category
5. custom/templates/CLAUDE.md merges:
   - Devkit: decision matrix, critical rules, mandatory checkpoints
   - Marvin: personality config, goals reference, capabilities
6. All merged files work correctly when installed via install.sh

## Test Cases
| # | Test | Input | Expected Output |
|---|------|-------|-----------------|
| 1 | Start command | /start in Claude Code | Shows briefing + state + skill recommendations |
| 2 | End command | /end in Claude Code | Saves session + updates state + offers commit |
| 3 | Help command | /help in Claude Code | Shows organized list of ALL commands |
| 4 | CLAUDE.md | Read generated CLAUDE.md | Contains decision matrix + personality + rules |

## Dependencies
- repo-init (needs upstream/ to read source files)

## Files
- custom/commands/start.md
- custom/commands/end.md
- custom/commands/update.md
- custom/commands/help.md
- custom/templates/CLAUDE.md
