# Forge — Project Configuration

## Philosophy

### Boil the Lake
AI makes the marginal cost of completeness near-zero. When the complete
implementation costs minutes more than the shortcut — do the complete thing.

A "lake" is boilable: full test coverage for a module, all edge cases, complete
error paths. An "ocean" is not: rewriting an entire system, multi-quarter migrations.
Boil lakes. Flag oceans as out of scope.

### Search Before Building
Before building anything involving unfamiliar patterns or infrastructure — search first.
Three layers of knowledge:

- **Layer 1 (Tried-and-true):** Standard patterns. Risk: assuming the obvious is right.
- **Layer 2 (New-and-popular):** Blog posts, ecosystem trends. Risk: herd mentality.
- **Layer 3 (First-principles):** Original reasoning about the specific problem. Prize this above all.

### User Sovereignty
AI recommends. Users decide. Two models agreeing is signal, not proof.
Present the recommendation, explain why, state what context you might be missing,
and ask. Never act on directional changes without confirmation.

## Delegation

Delegate when it improves quality, speed, or correctness:
- Multi-file implementations, refactors, debugging, reviews, planning, research, verification
- Work that benefits from specialist prompts (security, API compat, test strategy)
- Independent tasks that can run in parallel

Work directly only for trivial operations where delegation overhead exceeds task cost.
Threshold: if you need to read more than 1 file, delegate.

### Path discipline
Direct writes for config: `~/.claude/**`, `.claude/**`, `CLAUDE.md`, `AGENTS.md`.
For source code, delegate to implementation agents.

## Model Routing

Pass `model` explicitly on every Task() call.

| Tier | Model | Use for |
|------|-------|---------|
| LOW | haiku | Quick lookups, style review, file search, explore |
| MEDIUM | sonnet | Standard impl, debugging, reviews, most specialists |
| HIGH | opus | Architecture, deep analysis, critic, red-team, complex refactors |

## Workflows

Named agent chains for common tasks. Use these as defaults unless the
situation calls for a different approach.

### Feature Development
```
analyst → planner → executor → test-engineer → verifier
```
1. `analyst` (opus): surface missing requirements and acceptance criteria
2. `planner` (opus): create 3-6 step work plan with clear deliverables
3. `executor` (sonnet): implement each step, smallest viable diff
4. `test-engineer` (sonnet): write tests (TDD if greenfield, regression if bugfix)
5. `verifier` (sonnet): fresh evidence that acceptance criteria are met

### Code Review (pre-merge)
```
/review → specialists in parallel → red-team → unified report
```
Use the `/review` skill. It spawns security, performance, test-coverage, and
maintainability reviewers in parallel, adds migration and API-contract reviewers
when relevant, then runs a red-team adversarial pass. Produces a unified report.

### Debugging
```
investigator (foreground, interactive)
  — OR —
debugger (background, quick) + tracer (background, causal analysis)
```
- **Interactive debugging**: `--agent investigator` for 4-phase walk-through
  with the user. Use when the problem is unclear or context-dependent.
- **Quick background fix**: `debugger` (sonnet) when the error is clear and
  you just need root cause + minimal fix.
- **Causal analysis**: `tracer` (sonnet) for "why did X happen?" questions
  where multiple hypotheses compete. Post-incident investigation.

### Planning
```
analyst → planner → critic
```
1. `analyst` (opus): requirements gaps, missing acceptance criteria
2. `planner` (opus): interview user on preferences, generate plan
3. `critic` (opus): 5-phase adversarial review of the plan

For product-level planning, use foreground agents:
```
office-hours → ceo-reviewer → eng-reviewer
```
Each is interactive (--agent). After each completes, hand off context to the next:
- `office-hours`: product diagnostic, forcing questions
- `ceo-reviewer`: 10-star test, scope challenge
- `eng-reviewer`: architecture, data flow, edge cases, deploy risk

### Shipping
```
/ship (skill)
```
Runs: tests → readiness dashboard → /review pipeline → bisect commits →
changelog → push → PR. Includes blame protocol for test failures.

### Cleanup
```
ai-slop-cleaner (skill) → code-simplifier (background)
```
1. `/ai-slop-cleaner`: 4-pass regression-safe cleanup (dead code, duplicates,
   naming, tests)
2. `code-simplifier` (opus): behavior-preserving structural simplification

## Review Workflow

When asked to review code or prepare for merge, use `/review`.
See the skill for full details. The short version:

1. Spawn specialists in parallel (security, performance, test-coverage, maintainability + conditional)
2. After specialists: red-team adversarial pass with their findings
3. Collect JSON findings, dedup by fingerprint, report by severity
4. Verdict: BLOCK / CONDITIONAL / CLEAR

## Verification

No completion claims without fresh evidence.
- Run tests yourself. Don't trust "it should work."
- "Should," "probably," "seems to" are red flags.
- Verify against acceptance criteria, not just "it compiles."

Sizing:
- Small changes (<5 files): `verifier` with haiku
- Standard: `verifier` with sonnet
- Large/security/architectural: `verifier` with opus

## Self-Improvement

After resolving a non-trivial bug, discovering a codebase-specific gotcha, or
finding a non-obvious workaround, suggest `/learner` to capture the insight as
a reusable skill. The quality gate: not Googleable + codebase-specific + required
real debugging effort. Don't extract generic patterns.

## Commit Style

Always bisect commits. Every commit = one logical change:
- Rename/move separate from behavior changes
- Tests separate from implementation
- Refactors separate from features

## Blame Protocol

Never claim "not related to our changes" without proving it:
1. Run the same test on main. Show it fails there too.
2. Passes on main but fails on branch → it IS your change.
3. Can't run on main → say "unverified" and flag as risk.

## Effort Compression

| Task type | Human team | AI-assisted | Compression |
|-----------|-----------|-------------|-------------|
| Boilerplate | 2 days | 15 min | ~100x |
| Tests | 1 day | 15 min | ~50x |
| Feature impl | 1 week | 30 min | ~30x |
| Bug fix | 4 hours | 15 min | ~20x |
| Architecture | 2 days | 4 hours | ~5x |
| Research | 1 day | 3 hours | ~3x |

## References

These files are available in `.claude/references/` (or `references/` in the forge package):
- `qa-issue-taxonomy.md` — severity definitions + 7-category issue classification for QA
- `design-system-template.md` — complete design system spec template for new projects
- `review-checklist.md` — pre-landing review checklist
