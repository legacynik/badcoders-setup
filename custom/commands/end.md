---
description: End session - save context, update state, finalize logs, offer commit
---

# /end - End Session

Wrap up the current session, save all context for continuity, and optionally commit changes.

## Instructions

### 1. Summarize This Session
Review the conversation and extract:
- **Topics discussed** - What did we work on?
- **Decisions made** - What was decided?
- **Open threads** - What's unfinished or needs follow-up?
- **Action items** - What needs to happen next?
- **Files modified** - What changed?

### 2. Update Session Log
Get today's date with `date +%Y-%m-%d`.

Append to `_project_specs/session/daily/{TODAY}.md` (create if doesn't exist):
```markdown
## Session: {TIME}

### Topics
- {topic 1}
- {topic 2}

### Decisions
- {decision 1}

### Files Modified
- {file 1}: {what changed}

### Open Threads
- {thread 1}

### Next Actions
- {action 1}
```

If creating new file, add header: `# Session Log: {TODAY}`

### 3. Update State Files

**Update `state/current.md`** with:
- Any new priorities
- Changed project statuses
- New open threads
- Removed/completed items

**Update `_project_specs/session/current-state.md`** (if exists) with:
- Active task status
- Files being modified table
- Next steps for dev work
- Resume instructions for the next session

**Log decisions to `_project_specs/session/decisions.md`** (if any were made).

### 4. Offer Git Commit
Check if there are uncommitted changes with `git status`.
If there are changes:
- Show a summary of what changed
- Suggest a commit message
- Ask: "Want me to commit these changes?"
- Only commit if the user confirms

### 5. Confirm
Show a brief summary:
- What was logged
- Key items for next session
- State updated confirmation
- Whether changes were committed

Keep it concise.
