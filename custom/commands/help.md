---
description: Show all available commands organized by category
---

# /help - Command Reference

Show all available commands and integrations.

## Instructions

Display this organized reference:

```
# Available Commands

## Session Management
| Command    | What It Does                                    | Source  |
|------------|-------------------------------------------------|---------|
| /start     | Start session with briefing + workflow recommend | Merged  |
| /end       | End session, save state, offer git commit        | Merged  |
| /update    | Quick checkpoint (save progress mid-session)     | Merged  |
| /report    | Generate a weekly summary of work                | Marvin  |
| /status    | Check integration & workspace health             | Marvin  |

## Development
| Command              | What It Does                              | Source  |
|----------------------|-------------------------------------------|---------|
| /commit              | Review and commit git changes             | Marvin  |
| /code                | Open assistant in your IDE                | Marvin  |
| /initialize-project  | Bootstrap a new project with skills       | Devkit  |
| /analyze-repo        | Analyze repository structure and patterns | Devkit  |
| /analyze-workspace   | Analyze multi-repo workspace              | Devkit  |
| /spawn-team          | Spawn a team of specialized agents        | Devkit  |

## Collaboration
| Command              | What It Does                              | Source  |
|----------------------|-------------------------------------------|---------|
| /check-contributors  | Check contributor agreements              | Devkit  |
| /sync-contracts      | Sync team contracts across repos          | Devkit  |
| /update-code-index   | Update the code index for the project     | Devkit  |

## BMAD Method (if installed)
| Command              | What It Does                              | Source  |
|----------------------|-------------------------------------------|---------|
| /bmad-help           | Show all BMAD commands and workflows      | BMAD    |
| /bmad-brainstorming  | Guided brainstorming session              | BMAD    |
| /bmad-bmm-create-prd | Create a Product Requirements Document    | BMAD    |
| /bmad-bmm-sprint-*   | Sprint planning and status                | BMAD    |
| /bmad-bmm-dev-story  | Execute a user story                      | BMAD    |
| ...                  | Run /bmad-help for the full list          | BMAD    |

## Utilities
| Command    | What It Does                                    | Source  |
|------------|-------------------------------------------------|---------|
| /help      | Show this command reference                      | Merged  |
| /sync      | Get updates from upstream templates              | Marvin  |
```

### Show Current Integrations

Check what MCP servers are configured by running:
```bash
claude mcp list
```

Then display active integrations based on the output.

If no integrations are configured, say:
```
## Integrations
No integrations configured yet. Ask me to set one up!
```

### Offer Next Steps

End with:
```
---
Want me to help you set up an integration, start a session, or dive into a task?

Use /start to begin a session, or just ask me anything.
```

Wait for the user to respond or exit.
