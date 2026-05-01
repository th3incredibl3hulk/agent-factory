# Open Questions

## Phase 1: Publish Hook - 2026-04-11

- [ ] Should the hook run silently or print a status message ("Plan published to plans/connor branch")? — Affects whether the user knows publishing happened, but adding output could be noisy in long sessions.
- [ ] What happens when two team members edit plans simultaneously and both hooks fire? — Git push will fail for the second person since they're on different branches (`plans/alice` vs `plans/bob`), so this should be safe. But untested.
- [ ] Should `plans/TEMPLATE.md` be committed directly to main or go through PR flow? — It's infrastructure, not a plan. Probably direct to main or a separate setup PR.
- [ ] How should `owner` be derived for team members whose `git config user.name` includes spaces or doesn't match their GitHub username? — The hook needs a reliable mapping from local identity to filename. Current approach: `git config user.name` with spaces replaced by hyphens, lowercased. May need a `.plans-config` file if this is insufficient.
- [ ] Should the PR body include the full plan content or just metadata? — Full content makes the PR reviewable in GitHub without checking out the branch, but creates noise in PR history. Metadata-only keeps PRs clean but requires checkout to read.
- [ ] What `[skip ci]` convention does the team use, if any? — The commit message includes `[skip ci]` to avoid triggering CI on plan-only changes. Need to confirm this is the right skip token for whatever CI is configured.
- [ ] Should the skills directory exist in the sauce repo or should `/publish` live in forge-complete? — Current plan puts it in sauce. But if forge-complete is the "tools" repo and sauce is the "work" repo, the skill might belong in forge-complete. Depends on how skills are discovered across repos.
