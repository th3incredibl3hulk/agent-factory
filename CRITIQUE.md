# Forge — System Coherence Critique

An honest assessment of forge as a productivity system, not just a file collection.

---

## What works

**The review pipeline is the strongest part.** Seven specialists with structured
JSON output → red-team adversarial pass is a genuinely novel pattern. The two-pass
design (specialists then adversary) catches more than either alone. The JSON schema
enables dedup, filtering, and trend tracking that prose reviews can't. This is the
most production-ready piece.

**The debugging triad covers the full spectrum.** debugger (quick background fix),
tracer (causal analysis), investigator (interactive walk-through) — each serves a
different need. The tracer's evidence hierarchy and disconfirmation rules are unique
in the ecosystem.

**The safety skills are immediately useful.** careful + freeze are the kind of thing
you install once and forget until they save you from `rm -rf`-ing the wrong directory.
Hook-based, zero cognitive overhead.

**The philosophy section in CLAUDE.md is actionable.** "Boil the Lake" with the
lake/ocean heuristic, "Search Before Building" with the three-layer knowledge model,
and the effort compression table give concrete decision frameworks, not vague platitudes.

---

## What doesn't work

### 1. It's a parts catalog, not a system

The biggest problem: forge is 27 agents and 6 skills with no workflow glue. A user
opening this for the first time sees a wall of options and no guidance on how they
compose.

OMC solved this with explicit team compositions:
```
Feature Development: analyst → planner → executor → test-engineer → quality-reviewer → verifier
Bug Investigation: explore + debugger + executor + test-engineer + verifier
```

We dropped these. The CLAUDE.md has a review workflow but nothing for:
- Feature development (the most common task)
- Debugging (which of the 3 debugging agents do I start with?)
- Planning (analyst → planner → critic is implicit but never stated)
- Shipping (ship skill exists but doesn't reference review or verify agents)

**Fix:** Add a "Workflows" section to CLAUDE.md with 5-6 named chains that
compose the agents into end-to-end sequences. Not orchestration infrastructure
— just documentation of "when you want to do X, use these agents in this order."

### 2. Model field inconsistency

OMC agents use `model: claude-opus-4-6` (full model string). Phase 1 agents use
`model: opus` (alias). Both work in Claude Code, but the inconsistency signals
"assembled from parts" not "designed as a system."

**Fix:** Normalize all to aliases (`opus`, `sonnet`, `haiku`). They're shorter,
more readable, and Claude Code resolves them correctly.

### 3. Critic is trapped in foreground

The critic is classified foreground-only, but it's equally valuable as a background
agent. In OMC's workflow, the planner spawns critic as a background Task() to review
a plan. In our system, you can only use critic via `--agent critic`, which takes over
the session.

This is a real limitation: you can't spawn a planner, have it produce a plan, then
spawn a critic to review it, all in background. The user has to be the orchestrator
for a task that should be automatable.

**Fix:** Move critic to background, or duplicate it (critic for background review,
critic-session for interactive foreground review). The agent prompt works in both
modes — nothing in it requires interactivity.

### 4. No review findings aggregator

The seven review specialists produce structured JSON. The CLAUDE.md says "dedup by
fingerprint, report by severity." But the orchestrator (Claude's main context) has
to do this manually — parse 7 JSON outputs, merge, dedup, sort, and present.

This is the one place where a skill would add real value: a `/review` skill that
spawns the specialists, collects output, deduplicates, and presents a unified report.

**Fix:** Add a `review` skill that orchestrates the specialist pipeline. Not a new
agent — a workflow skill that spawns agents, waits, and aggregates.

### 5. No /unfreeze skill

The freeze skill tells users "run /unfreeze to remove the restriction." We didn't
create an unfreeze skill. It's a one-liner (`rm ~/.forge/freeze-dir.txt`) but the
missing skill breaks the user expectation.

**Fix:** Add a trivial unfreeze skill.

### 6. Ship skill lost its substance

gstack's ship had a review readiness dashboard, specific changelog methodology
(user-facing language, no internal details, branch-scoped entries), and E2E failure
blame integration. Our stripped version is "run tests, push, create PR" — a checklist
anyone could write in 5 minutes.

The blame protocol ended up in CLAUDE.md but is disconnected from the ship workflow
that should enforce it.

**Fix:** Enrich the ship skill. Add the review readiness dashboard (table of
checks with pass/fail). Add changelog methodology. Reference the blame protocol.
Make it opinionated — that's where gstack's value was.

### 7. References are disconnected from agents

We ship qa-issue-taxonomy.md, design-system-template.md, and review-checklist.md.
No agent references them. The designer doesn't know about the design template. The
review specialists don't know about the review checklist. The QA taxonomy isn't
referenced by any QA-related agent.

Reference docs only have value if something reads them.

**Fix:** Add a line to the relevant agents' prompts: "For issue classification,
reference `references/qa-issue-taxonomy.md`." Or embed the key content directly.

### 8. Foreground agents can't pipeline

office-hours → ceo-reviewer → eng-reviewer is a natural flow (product thinking →
product review → engineering review). But each is a foreground agent that takes over
the session. You can't chain them — you finish one, manually start the next, and
re-provide context each time.

gstack solved this with autoplan (CEO → design → eng pipeline). We have the individual
agents but no pipeline capability.

**Fix:** This is a real architectural limitation of foreground agents. Two options:
(a) Create an `autoplan` skill that spawns ceo-reviewer and eng-reviewer as
background tasks sequentially, feeding output between them. This sacrifices
interactivity for automation. (b) Have each foreground agent's output format include
a "handoff" section that tells the user what to do next, making the chain explicit
even if not automated.

### 9. No "start here" guidance

27 agents is overwhelming. A new user needs to know: "Install these 5, learn the
rest later." The README lists everything alphabetically by category, which is
organized but not prioritized.

**Fix:** Add a "Start here" section to the README:
```
Day 1: executor, explore, verifier, careful
Day 2: security-reviewer, test-coverage-reviewer, debugger
Day 3: critic, planner, investigator
Day 4+: Everything else
```

### 10. No self-improvement trigger

The learner skill exists but is entirely passive — the user has to explicitly invoke
`/learner` after a hard debugging session. Nothing prompts this. In OMC, the ralph
loop included automatic learning capture at session end. In gstack, every skill
preamble includes an "operational self-improvement" step.

**Fix:** Add a note to the CLAUDE.md: "After resolving a non-trivial bug or
discovering a codebase-specific gotcha, suggest `/learner` to capture the insight."
This makes the trigger behavioral (in CLAUDE.md) rather than infrastructural
(hooks/preamble).

---

## Missing pieces worth building

### High value, low effort:
1. **Workflows section in CLAUDE.md** — 5-6 named agent chains
2. **Model field normalization** — sed across all files
3. **/unfreeze skill** — trivial
4. **"Start here" in README** — 10 lines
5. **Self-improvement trigger in CLAUDE.md** — 3 lines

### High value, medium effort:
6. **/review skill** — orchestrates specialist pipeline + aggregates JSON
7. **Enriched ship skill** — readiness dashboard, changelog method, blame ref
8. **Reference links in agents** — add 1-2 lines per relevant agent
9. **Critic as background-capable** — move or duplicate

### Medium value, medium effort:
10. **Foreground handoff protocol** — each agent's output includes "next step"
11. **Autoplan skill** — sequential CEO → eng review pipeline

### Nice to have:
12. **An `onboard` skill** — runs deepinit + explore to generate AGENTS.md and
    a project summary, then suggests which forge agents are most relevant for
    this specific codebase (e.g., "this project has migrations — migration-reviewer
    is particularly relevant").

---

## Overall assessment

Forge is a strong collection of individual agents with weak system-level glue. The
individual prompts are high quality — the critic alone is worth the entire package,
and the review specialist pipeline is genuinely novel. But the package feels like
opening a professional toolkit where every tool is excellent but there's no manual
explaining which tool to reach for when.

The highest-leverage improvement is the Workflows section in CLAUDE.md. It costs
20 lines of documentation and transforms "here are 27 agents" into "here's how
to build a feature / debug a bug / review code / ship code." Everything else is
refinement.

The second highest-leverage improvement is the /review skill. The specialist
pipeline is forge's best feature, but right now the user has to manually orchestrate
7 parallel agent spawns and aggregate the output. A skill that does this automatically
would make the review pipeline genuinely one-command usable.

Third: fix the model inconsistency, add /unfreeze, and add "Start here" to the
README. These are 15 minutes of work that eliminate the most visible rough edges.

The system is at about 70% of its potential. The remaining 30% is almost entirely
workflow documentation and one orchestration skill — not more agents.
