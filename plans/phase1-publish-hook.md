# Phase 1: Publish Hook — Shared Agent Sync Layer

## Context

The Context Engine team loses coordination time because individual Claude Code
sessions produce work plans that stay trapped in those sessions. Phase 1 solves
publish: when anyone writes or edits a plan file, a hook automatically validates
format, commits to a branch, pushes, and opens/updates a PR. Zero manual effort.

**Target repo:** `~/collibra/sauce`
**Scope:** One week
**Branch protection:** Main is protected. All publishes go through PRs.

## Work Objectives

1. Define and enforce a plan format (YAML frontmatter + guided markdown body)
2. Create a PostToolUse hook that fires on Write/Edit to `plans/*.md`
3. Create a `/publish` skill as a manual escape hatch
4. Wire up the git workflow: branch, push, PR
5. Add instructions to the target repo's CLAUDE.md so agents know the conventions

## Guardrails

**Must have:**
- Zero compliance cost: hook fires automatically, no user action required
- Plan files publish "what and where," never implementation details ("how")
- Format validation: malformed frontmatter gets fixed, not rejected
- Idempotent: running publish twice produces the same result
- Works from any branch (publish branch is independent of feature work)

**Must NOT have:**
- Consume-side behavior (Phase 2)
- Jira integration (Phase 3)
- Any UI, dashboard, or notification system
- Changes to the forge-complete repo's core agent/skill infrastructure

---

## Plan Format Specification

### YAML Frontmatter Schema

```yaml
---
owner: <string>          # GitHub username. REQUIRED.
status: <enum>           # REQUIRED. One of: planning | active | blocked | paused | done
updated: <ISO-8601>      # REQUIRED. Auto-set by hook. e.g. 2026-04-11T14:30:00Z
areas:                   # REQUIRED. List of repo-relative directory paths this work touches.
  - poc/octopodus
  - scripts
dependencies:            # OPTIONAL. List of other owners whose work this depends on.
  - alice
blockers:                # OPTIONAL. Free-text list of what's blocking progress.
  - "Waiting on API schema finalization"
---
```

**Field rules:**
- `owner`: Derived from `git config user.name` or `whoami`. The hook auto-fills if missing.
- `status`: Must be one of the enum values. Hook normalizes casing. Defaults to `active` if missing.
- `updated`: Always overwritten by the hook to current UTC timestamp. Never trust user-supplied value.
- `areas`: At least one entry required. Hook warns but does not block if empty.
- `dependencies`: Empty list `[]` if none. Hook treats missing key as empty.
- `blockers`: Empty list `[]` if none. Hook treats missing key as empty.

### Markdown Body Template

Below the frontmatter, the body follows this guided structure. Agents generate
this content; humans should never need to write it manually.

```markdown
## Current Focus

<1-3 sentences: what is the primary thing being worked on right now>

## This Week

- <Bullet: concrete deliverable or milestone>
- <Bullet: concrete deliverable or milestone>
- <Bullet: concrete deliverable or milestone>

## What's Next

- <Bullet: what follows after current focus completes>

## Open Questions

- <Bullet: decisions needed, unknowns, things that affect others>
```

**Body rules:**
- Sections are optional but the hook preserves whatever the agent writes
- Content should be understandable by someone with zero context on the work
- No code snippets, no file paths below directory level, no implementation details
- Each bullet should be one sentence, plain language

---

## Task Flow

### Step 1: Plan format spec + template file

**Deliverables:**
- `plans/TEMPLATE.md` in `~/collibra/sauce` — the canonical template with the
  format spec above, used as both documentation and a reference for validation
- `plans/.gitkeep` to ensure the directory is tracked

**Files to create:**
- `~/collibra/sauce/plans/TEMPLATE.md`
- `~/collibra/sauce/plans/.gitkeep`

**Acceptance criteria:**
- TEMPLATE.md contains the full YAML frontmatter schema with field descriptions
- TEMPLATE.md contains the markdown body template with section guidance
- A human reading TEMPLATE.md can understand the format without any other context

---

### Step 2: PostToolUse hook script

**Deliverables:**
- `scripts/publish-plan.sh` — the hook script that fires after Write/Edit

**Files to create:**
- `~/collibra/sauce/scripts/publish-plan.sh`

**Hook behavior (detailed spec):**

1. **Read stdin** — receives JSON with tool name and tool input (includes `file_path`)
2. **Path filter** — extract `file_path`. If it does not match `*/plans/*.md` or
   if it matches `*/plans/TEMPLATE.md`, exit early with empty JSON `{}`
3. **Validate frontmatter** — parse YAML between `---` delimiters:
   - If `owner` is missing: fill from `git config user.name` or `whoami`
   - If `status` is missing: set to `active`
   - If `status` is not a valid enum value: set to `active`, log warning
   - Always overwrite `updated` with current UTC ISO-8601 timestamp
   - If `areas` is missing or empty: log warning (do not block)
   - If `dependencies` is missing: set to `[]`
   - If `blockers` is missing: set to `[]`
4. **Write back** — if any frontmatter fields were normalized, write the
   corrected file back (overwrite in place). This is critical: the hook
   ensures the committed file always has valid frontmatter.
5. **Git publish workflow:**
   - Determine the publish branch name: `plans/<owner>` (e.g. `plans/connor`)
   - `git stash --include-untracked` (save any in-progress work)
   - `git fetch origin`
   - Check if remote branch exists: `git ls-remote --heads origin plans/<owner>`
   - If exists: `git checkout plans/<owner> && git pull origin plans/<owner>`
   - If not: `git checkout -b plans/<owner> origin/main`
   - `git checkout <original-branch> -- plans/<owner>.md` (grab just the plan file)
   - `git add plans/<owner>.md`
   - `git commit -m "sync: update <owner>'s plan [skip ci]"`
   - `git push origin plans/<owner>`
   - Check if PR exists: `gh pr list --head plans/<owner> --json number --jq '.[0].number'`
   - If no PR: `gh pr create --base main --head plans/<owner> --title "Plans: <owner>" --body "Auto-synced plan for <owner>. Updated: <timestamp>"`
   - If PR exists: `gh pr edit <number> --body "Auto-synced plan for <owner>. Updated: <timestamp>"`
   - `git checkout <original-branch>`
   - `git stash pop` (if stash was created)
6. **Output** — return `{}` (PostToolUse hooks don't need to return decisions)

**Error handling:**
- If git operations fail (e.g. merge conflict), log the error to stderr, restore
  original branch, pop stash, and exit cleanly. Do not break the user's session.
- Wrap the entire git section in a trap that restores state on any failure.
- If `gh` is not available, skip PR creation and log a warning.

**Acceptance criteria:**
- Script is executable (`chmod +x`)
- Script handles the case where the file written is NOT a plan file (early exit)
- Script handles first-time publish (no branch, no PR) and subsequent publishes
- Script handles concurrent work (stash/restore does not lose in-progress changes)
- Script is idempotent: running it twice produces the same end state
- On any error, the user's working tree is restored to its pre-hook state

---

### Step 3: Hook configuration in the target repo

**Deliverables:**
- Hook configuration that wires `publish-plan.sh` to PostToolUse on Write and Edit

**Files to create or modify:**
- `~/collibra/sauce/.claude/settings.local.json` — add hooks section

**Configuration to add:**

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Write|Edit",
        "hooks": [
          {
            "type": "command",
            "command": "./scripts/publish-plan.sh",
            "timeout": 30000
          }
        ]
      }
    ]
  }
}
```

This merges with the existing `permissions` block in settings.local.json.

**Acceptance criteria:**
- Hook fires after every Write and Edit operation in the sauce repo
- Hook does NOT fire for Read, Bash, Glob, or Grep operations
- Existing permissions in settings.local.json are preserved
- The 30s timeout prevents the hook from blocking the session if git is slow

---

### Step 4: `/publish` skill (manual escape hatch)

**Deliverables:**
- A `/publish` skill in `~/collibra/sauce` that lets users manually trigger
  plan publishing when the hook did not fire (e.g. file was edited outside
  Claude Code, or user wants to force-sync)

**Files to create:**
- `~/collibra/sauce/skills/publish/SKILL.md`

**Skill spec:**

```yaml
---
name: publish
version: 1.0.0
description: >
  Manually publish your current plan to the shared plans directory.
  Use when: "publish", "sync my plan", "push my plan", or when you
  want to force-publish after editing a plan outside Claude Code.
---
```

**Skill body behavior:**
1. Determine the current user: `git config user.name` or `whoami`
2. Check if `plans/<owner>.md` exists
3. If it exists: validate frontmatter (same rules as hook), normalize, then
   run the git publish workflow (same as hook step 5)
4. If it does not exist: tell the user no plan file was found and point them
   to `plans/TEMPLATE.md`

The skill reuses the same `scripts/publish-plan.sh` by invoking it directly,
or extracts the git workflow into a shared function. Executor decides the
cleanest approach, but the logic must not be duplicated.

**Acceptance criteria:**
- `/publish` can be invoked from any Claude Code session in the sauce repo
- Running `/publish` when no plan exists gives a clear error message
- Running `/publish` when a plan exists pushes it and opens/updates a PR
- The skill does not duplicate logic from the hook script

---

### Step 5: CLAUDE.md instructions + documentation

**Deliverables:**
- Updated `~/collibra/sauce/CLAUDE.md` with plan conventions
- A brief section in the design doc noting Phase 1 as implemented

**Files to modify:**
- `~/collibra/sauce/CLAUDE.md`
- `~/collibra/sauce/docs/design-shared-agent-sync.md`

**CLAUDE.md additions:**

```markdown
## Shared Plans

Team members publish work plans to `plans/{username}.md`. These are
auto-synced via a PostToolUse hook whenever a plan file is written or edited.

### Plan format
- YAML frontmatter: owner, status, updated, areas, dependencies, blockers
- Markdown body: Current Focus, This Week, What's Next, Open Questions
- See `plans/TEMPLATE.md` for the full spec

### How it works
- Write or edit `plans/<your-name>.md` and the hook handles the rest
- The hook creates a `plans/<owner>` branch, pushes, and opens a PR
- Use `/publish` to manually sync if needed

### Rules
- Publish what and where, never how (no implementation details)
- Keep bullets to one sentence, plain language
- The `updated` timestamp is set automatically — do not set it manually
```

**Acceptance criteria:**
- Any agent reading CLAUDE.md understands the plan convention and format
- The design doc reflects that Phase 1 is implemented with a brief summary

---

## Success Criteria for Phase 1 Completion

1. **Format works:** A plan file written to `plans/connor.md` has valid YAML
   frontmatter with all required fields populated (owner, status, updated, areas)
2. **Hook fires:** After any Write or Edit to `plans/*.md`, the hook runs
   automatically without user intervention
3. **Branch + PR:** The hook creates a `plans/<owner>` branch, pushes the plan
   file, and opens a PR against main (or updates the existing PR)
4. **Idempotent:** Editing the plan file 5 times in a row produces 5 commits
   on the same branch and the PR body reflects the latest timestamp
5. **No data loss:** The hook's stash/restore cycle never loses in-progress
   work on the user's current branch
6. **Manual fallback:** `/publish` successfully syncs a plan that was edited
   outside the hook's trigger path
7. **Zero compliance cost:** A team member who writes a plan file as part of
   their normal workflow has their plan published without doing anything extra
8. **Documentation:** CLAUDE.md in the sauce repo explains the convention
   clearly enough that a new team member's agent can follow it

## Commit Strategy (Bisected)

1. `plans/TEMPLATE.md` + `.gitkeep` (format spec)
2. `scripts/publish-plan.sh` (hook script)
3. `.claude/settings.local.json` update (hook wiring)
4. `skills/publish/SKILL.md` (manual skill)
5. `CLAUDE.md` + design doc updates (documentation)

Each commit is independently reviewable and revertible.
