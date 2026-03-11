---
description: Quick checkpoint - save progress without ending session
---

# /update - Quick Context Checkpoint

Lightweight save without ending the session. Use frequently to preserve context.

## Instructions

### 1. Identify What Changed
Quickly scan the recent conversation for:
- Topics worked on
- Decisions made
- Files created/modified
- Any state changes needed

Keep it brief. No full summary needed.

### 2. Append to Session Log
Get today's date: `date +%Y-%m-%d`

Append to `_project_specs/session/daily/{TODAY}.md`:
```markdown
## Update: {TIME}
- {what was worked on, 1-3 bullets}
```

If file doesn't exist, create with header: `# Session Log: {TODAY}`

### 3. Update Dev Session State
Update `_project_specs/session/current-state.md` (if exists):
- Current active task
- Progress and phase (exploring/planning/implementing/testing/debugging)
- Files being modified with status
- Next steps

Apply the tiered checkpoint logic:
- **Quick Update**: After any small task completion -> update active task and next steps
- **Full Checkpoint**: After significant changes, decisions, or ~20 tool calls -> update full current-state.md + log decisions
- **Archive**: After major feature completion -> create archive entry in `_project_specs/session/archive/`

### 4. Update State (if needed)
Only update `state/current.md` if something actually changed:
- New open thread
- Completed item
- Changed priority
- New task discovered

Skip if nothing material changed.

### 5. Confirm (minimal)
One line: "Checkpointed: {brief description}"

No summary. No "next actions" list. Just confirm the save.
