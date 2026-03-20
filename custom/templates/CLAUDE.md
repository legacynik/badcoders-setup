# Development Rules

## TDD (Non-Negotiable)

Every feature and bug fix follows this cycle:

    RED → GREEN → QUALITY GATE → REFACTOR → commit

1. Write a failing test first
2. Watch it fail (proves it tests the right thing)
3. Write minimal code to pass
4. Run test-quality-gate (see below)
5. Refactor if needed
6. Commit

No production code without a failing test first. No exceptions.

## Test Quality Gate (After Every GREEN)

Before considering any test complete:

1. **Anti-mirror**: tests must NOT reimplement production logic. Assert known outputs, not recalculated values
2. **Boundary analysis**: every function needs zero/empty/null + MAX/MIN/off-by-one + error path + happy path tests
3. **Property-based**: business logic gets fast-check (TS) or hypothesis (Python) tests
4. **Mutation score**: >= 80% if Stryker/mutmut is configured
5. **No mock abuse**: mocks ONLY for external APIs. DB, internal modules = real implementations

This applies to ALL workflows: subagent-driven-development, dispatching-parallel-agents, spawn-team, agent-teams, iterative-development.

## Pre-Commit Checklist

Before every commit:
- [ ] All tests pass
- [ ] Lint clean
- [ ] Type check passes
- [ ] No secrets in code
- [ ] No .env files committed

## Pre-Push

`/code-review` runs automatically via pre-push hook.
- Critical/High = push BLOCKED
- Medium/Low = advisory, can push

## Real Testing (Pre-Merge)

Unit tests passing is NOT enough. Before merging:
- [ ] App running and manually tested
- [ ] Endpoints called with curl/Postman
- [ ] Data verified in DB
- [ ] UI verified visually
- [ ] Edge cases tested (errors, empty states, limits)
- [ ] Logs checked for errors/warnings

## Code Style

- Small functions (< 20 lines)
- Max 3 params per function
- Max 200 lines per file
- DRY, YAGNI, KISS
- Comments only where logic isn't self-evident

## Copy Rules

- MAI usare `--` (doppio trattino) nel copy. Riformula.
- Ritmo a cascata: corta. corta. corta. **bomba.**
- Mai dall'alto: compagno di viaggio, non guru
