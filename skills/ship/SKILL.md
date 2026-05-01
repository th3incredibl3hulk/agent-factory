---
name: ship
version: 2.0.0
description: >
  Ship workflow: tests, review pipeline, changelog, bisected commits, push, PR.
  Use when: "ship", "deploy", "push to main", "create a PR", "merge and push",
  "get it deployed", or when the user says code is ready to land.
---

# /ship — Ship Workflow

Complete shipping workflow from working branch to pull request.

## Step 0: Detect Base Branch

```bash
BRANCH=$(git branch --show-current)
echo "Current branch: $BRANCH"
BASE=$(gh pr view --json baseRefName -q '.baseRefName' 2>/dev/null || \
       gh repo view --json defaultBranchRef -q '.defaultBranchRef.name' 2>/dev/null || \
       echo "main")
git fetch origin "$BASE" 2>/dev/null
echo "Base branch: $BASE"
echo "Commits on branch:"
git log --oneline "origin/$BASE..HEAD"
```

If on main/master, stop and ask the user to create a feature branch first.

## Step 1: Run Tests

Read CLAUDE.md for the project's test command. If not specified, detect:
```bash
[ -f "package.json" ] && echo "Node: try 'npm test' or 'bun test'"
[ -f "Cargo.toml" ] && echo "Rust: try 'cargo test'"
[ -f "go.mod" ] && echo "Go: try 'go test ./...'"
[ -f "pyproject.toml" ] && echo "Python: try 'pytest'"
[ -f "Makefile" ] && grep -q "test:" Makefile && echo "Make: try 'make test'"
```

Run the test suite. **If tests fail, stop shipping.** Do not skip or override.

If a test failure looks unrelated to this branch, apply the blame protocol:
1. Run the same test on base: `git stash && git checkout $BASE && <test> && git checkout - && git stash pop`
2. Fails on base too → pre-existing, note in PR body, continue
3. Passes on base → it IS your change, fix before shipping
4. Can't run on base → say "unverified" and flag as risk

## Step 2: Review Readiness Dashboard

| Check | How | Status |
|-------|-----|--------|
| Tests pass | Step 1 result | ✅ / ❌ |
| No debug code | `git diff origin/$BASE...HEAD \| grep -nE 'console\\.log\|debugger\|print\\(\|HACK\|FIXME'` | ✅ / ❌ |
| No secrets | `git diff origin/$BASE...HEAD \| grep -nEi 'api.?key\|password\|secret\|token.*=.*[\"'"'"']'` | ✅ / ❌ |
| No binaries | `git diff --stat origin/$BASE...HEAD \| grep -E '\\.(exe\|bin\|dll\|so\|dylib)$'` | ✅ / ❌ |
| No .env files | `git diff --name-only origin/$BASE...HEAD \| grep '\\.env'` | ✅ / ❌ |
| Build passes | Project build command | ✅ / ❌ |

If ANY check fails, fix before proceeding.

## Step 3: Run Review Pipeline

Invoke `/review` to run the specialist review pipeline (parallel specialists + red-team).

- BLOCK (CRITICAL/HIGH findings) → stop, fix first
- CONDITIONAL (MEDIUM only) → ask user whether to proceed or fix
- CLEAR → continue

## Step 4: Bisect Commits

```bash
git log --oneline "origin/$BASE..HEAD"
```

If any commit covers multiple concerns, split:
- Config separate from logic
- Tests separate from implementation
- Refactors separate from features

Detect commit style from `git log -20 --oneline` and match.

## Step 5: Update CHANGELOG

```bash
[ -f CHANGELOG.md ] && echo "CHANGELOG exists" || echo "No CHANGELOG — skip"
```

If CHANGELOG.md exists:
- Lead with what users can now **do**, not implementation details
- Plain language: "You can now..." not "Refactored the..."
- Never mention internal tracking or contributor-facing details
- Verify version sequence: `grep "^## \[" CHANGELOG.md | head -5`

## Step 6: Push and Create PR

```bash
git push origin HEAD
gh pr create --base "$BASE" --fill
```

## Step 7: Post-Ship

Report: branch, PR URL, what shipped, review verdict, follow-up items.

If the session involved non-trivial debugging or codebase-specific discoveries:
"This session had insights worth capturing. Want me to run `/learner`?"
