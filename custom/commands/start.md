---
description: Start session - load context, briefing, detect task type, recommend workflow
---

# /start - Start Session

Start up as your AI assistant. Load full context, give a briefing, and recommend the best workflow for today.

## Instructions

### 1. Establish Date
Run `date +%Y-%m-%d` to get today's date. Store as TODAY.

### 2. Load Context (read these files in order)
- `CLAUDE.md` - Core instructions and project context
- `state/goals.md` - Your goals and objectives
- `state/current.md` - Current priorities and state
- `_project_specs/session/daily/{TODAY}.md` - If exists, we're resuming today's session
- If no today file, read the most recent file in `_project_specs/session/daily/` for continuity
- `_project_specs/session/current-state.md` - Dev session state (if exists)
- `_project_specs/session/decisions.md` - Recent decisions (last 5 entries, if exists)

### 3. Detect Task Type
Based on context from state files and any user input, detect the primary task type:
- **n8n**: Workflow automation (n8n nodes, connections, credentials)
- **UI**: Frontend work (React, CSS, components, layouts)
- **Backend**: API, database, server-side logic
- **Feature**: Full-stack feature spanning multiple areas
- **Planning**: Architecture, specs, project planning
- **Session**: General session management, reviews, reports

### 4. Recommend Skills and Workflow
Based on the detected task type, suggest:
- Relevant skills to load (from `.claude/skills/`)
- Recommended workflow approach (TDD, iterative, exploratory)
- Key files to review before starting

### 5. Present Briefing
Give a concise briefing:
- Date and day of week
- Top priorities from state/current.md
- Progress toward goals
- Dev session state (if resuming from current-state.md)
- Open threads or items needing attention
- Detected task type and recommended workflow
- Ask how to help today

Keep it concise. Offer details on request.

If resuming a session (today's log exists), acknowledge what was already covered.
