# Shared Agent Sync Layer — Design Document

## Problem
A newly formed AI-native team (engineers, POs, data scientists) loses half a day
per person daily to coordination overhead: dropped work, missed handoffs, lost
context, no predictability, no deadline visibility, ambiguous ownership, no work
sequencing. There is no PM headcount and no plan to hire one. Everyone already
works in Claude Code with a shared repo and shared CLAUDE.md.

## Key Insight
The insight is not "more agents" but "shared agents." Every team member already
runs Claude Code sessions that produce work plans, research summaries, and context.
Today that context is trapped in individual sessions. If those sessions published
their state automatically (via hooks, at zero cost to the individual), and consumed
others' published state as input, coordination becomes a byproduct of working —
not a separate activity.

The critical observation: Claude Code hooks make publishing free. A shared repo
makes consumption trivial. The network effect — your plans improve when informed
by others' plans — creates a pull incentive to both publish and consume.

## Target User
A senior engineer on the Context Engine team. Remote, different timezone from
half the team. Starts Monday morning, opens Claude Code, needs to know: what
changed while I was offline? What is everyone working on this week? Are there
dependencies on my work I do not know about? Did anyone's plan shift in a way
that affects my sequencing? Today they spend 30-60 minutes in Slack threads and
standup recordings piecing this together. With the sync layer, this context is
already in their session when they start planning.

## Narrowest Wedge
A set of Claude Code hooks that:
1. After planning, write a structured summary of the individual's current work
   plan to a shared directory in the repo (`plans/{username}.md`).
2. Before planning, read all other plans from the shared directory and inject
   them as context into the session.

No Jira. No UI. No intelligent filtering. Just publish and consume, automatically.

## Build Order
| Phase | What | When | Success Metric |
|-------|------|------|----------------|
| 1 | Publish hook: write plans to shared directory | Week 1 | Every team member's plan visible in one place, no manual effort |
| 2 | Consume hook: inject others' plans as context before planning | Week 2 | At least one person reports their plan changed due to seeing others' context |
| 3 | Jira sync adapter (one-way push) | Week 3, only if needed | External stakeholders see progress without manual Jira updates |

## What NOT to Build Yet
- Bidirectional Jira sync (one-way push only)
- Automatic relevance filtering or intelligent context surfacing
- Multi-team support or generalization
- Any UI, dashboard, or visualization
- The "PM replacement" narrative — this is a sync layer, not a role replacement

## Open Questions
- What is the right structure for a published plan? Too detailed = noise. Too
  sparse = useless. The format needs iteration with real usage.
- What gets published vs. what stays private? Exploratory dead ends, abandoned
  approaches, and half-formed ideas should probably not broadcast. Where is
  the line?
- How does this handle stale plans? If someone does not plan for three days,
  does their last plan mislead others?
- At what team size does "inject all plans as context" break down and require
  filtering?
- The team is <2 weeks old. Are the coordination pain points stable, or will
  they shift as the team finds its rhythm?

## Risks
- **Network of two problem**: With a tiny team in early days, the consume side
  may feel empty, making publishing feel like compliance — the exact thing
  this is trying to eliminate. Mitigation: over-invest in making consumption
  feel valuable from day one.
- **Quality of auto-generated plans**: If published plans are noisy or
  inconsistent, humans will start editing before publishing, reintroducing
  compliance cost. The synthesis quality IS the product.
- **Jira gravity**: If Jira sync is built too early, its data model will
  distort the internal representation. Build the internal format first; Jira
  is an export adapter.
- **Building for pain that has not stabilized**: The team is new. Coordination
  patterns are not yet established. The actual failure modes may differ from
  what is anticipated based on past experience.

## Recommended Next Step
Use the planner agent to create a detailed work plan for Phase 1: the publish
hook that writes structured plan summaries to a shared directory in the repo.
Scope it to one week. Include the plan format design as the first task — that
is the hardest part, not the hook mechanics.
