---
name: test-quality-gate
description: >
  Validates test quality after TDD green phase. Use after every test suite
  is written — automatically triggered after GREEN in TDD cycle. Enforces
  anti-mirror checks, boundary analysis, property-based testing, and
  mutation score. Applies to ALL workflows: subagent-driven-development,
  dispatching-parallel-agents, spawn-team, agent-teams, iterative-development.
---

# Test Quality Gate

## When This Runs

After every GREEN phase in TDD. The cycle becomes:

    RED → GREEN → **QUALITY GATE** → REFACTOR → next test

This is NOT optional. If you write tests, you run the gate.

## Rules (MANDATORY)

### 1. Anti-Mirror Check

Verify tests don't copy production logic. A test that reimplements the
function it tests proves nothing.

BAD (mirror — test re-does the calculation):
```typescript
function calculateTotal(price: number, tax: number) { return price * (1 + tax) }
// Test mirrors the logic:
expect(calculateTotal(100, 0.2)).toBe(100 * (1 + 0.2))
```

GOOD (behavior — test asserts known outputs):
```typescript
expect(calculateTotal(100, 0.2)).toBe(120)
expect(calculateTotal(0, 0.2)).toBe(0)
expect(calculateTotal(100, 0)).toBe(100)
```

### 2. Boundary Analysis (minimum per function)

Every function under test MUST have at least:
- 1 zero/empty/null input test
- 1 boundary value test (MAX, MIN, off-by-one)
- 1 error/exception path test
- 1 happy path test (this is what AI gives you. not enough alone)

```typescript
// Example for a paginate(items, page, pageSize) function:
test('empty array returns empty page', () => { ... })           // zero
test('page beyond last returns empty', () => { ... })           // boundary
test('negative page throws', () => { ... })                     // error
test('first page returns correct items', () => { ... })         // happy
```

### 3. Property-Based Testing (for business logic)

For any function with business logic (calculations, transformations,
validations), add at least one property-based test.

TypeScript: use fast-check
Python: use hypothesis

```typescript
import fc from 'fast-check'

test('discount is always between 0 and original price', () => {
  fc.assert(fc.property(
    fc.float({ min: 0, max: 10000 }),
    fc.float({ min: 0, max: 1 }),
    (price, rate) => {
      const result = applyDiscount(price, rate)
      return result >= 0 && result <= price
    }
  ))
})
```

Skip property-based for: simple CRUD, UI components, config files.

### 4. Mutation Score Check (when available)

If Stryker (JS/TS) or mutmut (Python) is configured in the project:
- Run mutation testing on the new/modified test file
- Target: mutation score >= 80%
- Below 80%: strengthen assertions, add edge cases, re-run

If mutation testing is NOT configured, log a recommendation but don't block.

```bash
# JS/TS
npx stryker run --mutate "src/path/to/file.ts"

# Python
mutmut run --paths-to-mutate=src/path/to/file.py
```

### 5. No Mock Abuse

- Mocks ONLY for external APIs (third-party services, network calls)
- Database: use real DB or test containers, NOT mocks
- Internal modules: use real implementations, NOT mocks
- If you need to mock more than 2 things, the design is too coupled

## Checklist

Before marking tests complete, verify ALL:

- [ ] No test mirrors production logic (anti-mirror)
- [ ] Each function has zero/boundary/error/happy tests
- [ ] Business logic has property-based tests (fast-check / hypothesis)
- [ ] Mutation score >= 80% (if tool configured)
- [ ] Mocks only for external APIs
- [ ] Test names describe behavior, not implementation
- [ ] Tests run independently (no shared mutable state)
