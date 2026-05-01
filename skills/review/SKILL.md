---
name: review
version: 1.0.0
description: >
  Pre-merge code review pipeline. Spawns specialist reviewers in parallel, collects
  structured JSON findings, deduplicates by fingerprint, then runs a red-team
  adversarial pass on what the specialists missed. Produces a unified report sorted
  by severity. Use when: "review", "code review", "pre-landing review", "check my
  diff", "review this PR", or before merging any feature branch.
---

# /review — Specialist Review Pipeline

Automated multi-specialist code review with structured findings.

## Step 0: Get the Diff

```bash
BASE=$(gh pr view --json baseRefName -q '.baseRefName' 2>/dev/null || \
       gh repo view --json defaultBranchRef -q '.defaultBranchRef.name' 2>/dev/null || \
       echo "main")
git fetch origin "$BASE" 2>/dev/null
echo "Base: $BASE"
echo "Files changed:"
git diff --stat "origin/$BASE...HEAD"
echo ""
echo "Lines changed:"
git diff --shortstat "origin/$BASE...HEAD"
```

## Step 1: Classify the Diff

Analyze the changed files to determine which specialists to spawn:

```bash
DIFF_FILES=$(git diff --name-only "origin/$BASE...HEAD")
echo "$DIFF_FILES"
```

Determine scope flags:
- **SCOPE_BACKEND**: Any server-side code changed (.ts, .py, .go, .rs, .java in src/, app/, lib/, api/)
- **SCOPE_FRONTEND**: Any client-side code changed (.tsx, .jsx, .vue, .svelte, CSS)
- **SCOPE_AUTH**: Any auth/permission/session/token code changed
- **SCOPE_API**: Any route, controller, or endpoint definition changed
- **SCOPE_MIGRATIONS**: Any migration/schema files changed
- **DIFF_SIZE**: Count of changed lines

## Step 2: Spawn Specialists in Parallel

Always spawn (every review):
- `Task(subagent_type="test-coverage-reviewer", model="sonnet", prompt="...")`
- `Task(subagent_type="maintainability-reviewer", model="haiku", prompt="...")`

Spawn if SCOPE_BACKEND or SCOPE_FRONTEND:
- `Task(subagent_type="performance-reviewer", model="sonnet", prompt="...")`

Spawn if SCOPE_AUTH or (SCOPE_BACKEND and DIFF_SIZE > 100):
- `Task(subagent_type="security-reviewer", model="sonnet", prompt="...")`

Spawn if SCOPE_MIGRATIONS:
- `Task(subagent_type="migration-reviewer", model="sonnet", prompt="...")`

Spawn if SCOPE_API:
- `Task(subagent_type="api-contract-reviewer", model="sonnet", prompt="...")`

For each specialist, provide this prompt structure:
```
Review the following diff against the base branch ($BASE).
Focus on your specialty area. Output one JSON finding per line using the schema:
{"severity":"CRITICAL|HIGH|MEDIUM|LOW","confidence":N,"path":"file","line":N,
 "category":"...","summary":"...","fix":"...","fingerprint":"path:line:category",
 "specialist":"your-name"}

If no findings: output NO FINDINGS.
After findings, output a summary: {"type":"summary","total":N,...,"specialist":"your-name"}

The diff:
<include git diff output or reference files>
```

## Step 3: Collect and Deduplicate

After all specialists complete, collect their output:

1. Parse each specialist's response for JSON lines
2. Deduplicate by `fingerprint` field (same file:line:category = same finding)
3. When duplicated, keep the higher-severity version
4. Sort: CRITICAL first, then HIGH, MEDIUM, LOW

## Step 4: Red Team Pass

If DIFF_SIZE > 200 OR any specialist found CRITICAL findings:

```
Task(subagent_type="red-team-reviewer", model="opus", prompt="
  The following specialists reviewed this diff and produced these findings:
  <paste specialist findings>

  Your job: find what they MISSED. Think adversarially.
  Focus on: silent failures, trust assumption exploits, cross-category issues,
  integration boundary failures.
  Output format: same JSON schema with specialist='red-team-reviewer'.

  The diff:
  <include diff>
")
```

Merge red-team findings into the main list (they won't have duplicate fingerprints
since the red-team explicitly avoids repeating existing findings).

## Step 5: Present Unified Report

```markdown
## Code Review Report

**Branch:** {branch} → {base}
**Files changed:** {N}  |  **Lines:** +{added} / -{removed}
**Specialists run:** {list}

### CRITICAL ({count})
{findings sorted by confidence descending}

### HIGH ({count})
{findings}

### MEDIUM ({count})
{findings}

### LOW / INFORMATIONAL ({count})
{findings}

### Verdict
{BLOCK — has CRITICAL or HIGH findings}
{CONDITIONAL — has MEDIUM findings only}
{CLEAR — only LOW/INFORMATIONAL or no findings}

### Specialists Summary
| Specialist | Findings | Top Severity |
|------------|----------|-------------|
| security-reviewer | N | CRITICAL/HIGH/etc |
| ... | ... | ... |
```

## Step 6: Offer Follow-up

If verdict is BLOCK or CONDITIONAL, ask the user:
- "Want me to fix the CRITICAL/HIGH findings? I'll use the executor agent."
- "Want a detailed explanation of any specific finding?"

If verdict is CLEAR:
- "Review passed. Ready for /ship?"

## Notes

- The diff is the primary input — specialists review what changed, not the whole codebase
- Each specialist runs in its own context, so parallel execution doesn't cause context competition
- Red-team only runs for large or high-severity diffs — small clean diffs skip it
- The JSON schema enables tooling: `jq 'select(.severity == "CRITICAL")'` works on the raw output
- Reference: `references/review-checklist.md` has the full pre-landing checklist
