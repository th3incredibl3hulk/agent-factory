# Forge

27 agents + 8 skills + CLAUDE.md for Claude Code. Standalone, zero dependencies.

Built from [oh-my-claudecode](https://github.com/yeachan-heo/oh-my-claudecode)
(agent prompts, delegation) and [gstack](https://github.com/garrytan/gstack)
(specialist checklists, philosophy, safety). When both covered the same domain,
the deeper methodology won.

## Install

```bash
tar xzf forge-complete.tar.gz
cp agents/background/*.md agents/foreground/*.md ~/.claude/agents/
cp -r skills/* ~/.claude/skills/
cp CLAUDE.md .claude/CLAUDE.md          # project-level (or ~/.claude/CLAUDE.md for global)
cp -r references/ .claude/references/   # optional
```

## Start here

Don't install all 27 agents at once. Start with 5, add as needed:

**Day 1 — the essentials:**
- `executor` — implements code changes
- `explore` — finds files and patterns
- `verifier` — checks your work with evidence
- `careful` skill — prevents `rm -rf` disasters

**Day 2 — review and debug:**
- `/review` skill — one-command specialist review pipeline
- `debugger` — quick background root cause analysis
- `investigator` — interactive debugging (via `--agent investigator`)

**Day 3 — planning and quality:**
- `critic` — adversarial plan review (the best agent in the set)
- `planner` — structured planning via interview
- `test-engineer` — TDD enforcement

**Day 4+ — the full roster** as your workflow demands it.

## Background agents (19) — spawned via Task()

**Review specialists** (structured JSON output, run via `/review` skill):

| Agent | Model | Domain |
|-------|-------|--------|
| `security-reviewer` | sonnet | Auth bypass, injection, crypto, secrets, XSS, deserialization |
| `performance-reviewer` | sonnet | N+1, indexes, O(n²), bundle size, render perf |
| `migration-reviewer` | sonnet | Reversibility, lock duration, backfill, multi-phase deploy |
| `api-contract-reviewer` | sonnet | Breaking changes, versioning, backwards compat |
| `test-coverage-reviewer` | sonnet | Negative paths, edge cases, isolation, flaky patterns |
| `maintainability-reviewer` | haiku | Dead code, magic numbers, DRY, conditional side effects |
| `red-team-reviewer` | opus | Adversarial pass — finds what other specialists missed |

**Build/analysis:**

| Agent | Model | Role |
|-------|-------|------|
| `architect` | opus | Read-only analysis, debugging, architecture decisions |
| `critic` | opus | 5-phase plan review, adversarial escalation, self-audit |
| `debugger` | sonnet | Root cause analysis, build errors, 3-failure escalation |
| `executor` | sonnet | Implementation, smallest viable diff |
| `explore` | haiku | Codebase search, parallel queries, context budget |
| `verifier` | sonnet | Fresh-evidence completion checks |
| `tracer` | sonnet | Competing hypotheses, evidence hierarchy, disconfirmation |
| `scientist` | sonnet | Statistical analysis, hypothesis testing |
| `designer` | sonnet | UI/UX, anti-AI-slop, framework detection |
| `git-master` | sonnet | Atomic commits, style detection, rebase |
| `code-simplifier` | opus | Behavior-preserving cleanup |
| `writer` | haiku | Docs with verified examples |

Note: `critic` is background-capable (spawned via Task for plan review) AND
foreground-capable (invoked via `--agent critic` for interactive review).

## Foreground agents (8) — invoked via --agent

| Agent | Model | Role |
|-------|-------|------|
| `analyst` | opus | Requirements gaps, acceptance criteria |
| `planner` | opus | Interview-based planning, 3-6 steps |
| `test-engineer` | sonnet | TDD iron law enforcement |
| `investigator` | sonnet | 4-phase interactive debugging |
| `office-hours` | opus | Product diagnostic / builder brainstorm |
| `ceo-reviewer` | opus | 10-star test, scope challenge |
| `eng-reviewer` | opus | Data flow, edge cases, deploy risk |
| `retro` | sonnet | Weekly retro from git history |

**Foreground handoff:** Each foreground agent's output includes a recommended
next step. After `office-hours` → try `--agent ceo-reviewer`. After `ceo-reviewer`
→ try `--agent eng-reviewer`. After `planner` → spawn `critic` as background Task.

## Skills (8)

| Skill | What it does |
|-------|-------------|
| `/review` | **Orchestrates the full specialist review pipeline** — parallel specialists + red-team + unified report |
| `/ship` | Tests → readiness dashboard → review → changelog → push → PR |
| `/careful` | PreToolUse hook: warns before destructive commands |
| `/freeze` | PreToolUse hook: blocks edits outside a directory |
| `/unfreeze` | Removes /freeze restriction |
| `/ai-slop-cleaner` | 4-pass regression-safe code cleanup |
| `/deepinit` | Hierarchical AGENTS.md generator |
| `/learner` | Quality-gated skill extraction |

## Workflows (in CLAUDE.md)

The CLAUDE.md defines named agent chains for common tasks:

| Workflow | Chain |
|----------|-------|
| Feature dev | analyst → planner → executor → test-engineer → verifier |
| Code review | `/review` skill (specialist pipeline + red-team) |
| Debugging | `--agent investigator` (interactive) OR debugger + tracer (background) |
| Planning | analyst → planner → critic |
| Product planning | `--agent office-hours` → `--agent ceo-reviewer` → `--agent eng-reviewer` |
| Shipping | `/ship` skill (tests + review + changelog + push) |
| Cleanup | `/ai-slop-cleaner` → code-simplifier |
