---
name: careful
version: 1.0.0
description: >
  Safety guardrails for destructive commands. Warns before rm -rf, DROP TABLE,
  force-push, git reset --hard, kubectl delete, and similar destructive operations.
  User can override each warning. Use when: "be careful", "safety mode", "prod mode",
  "careful mode", or when touching production systems, debugging live environments,
  or working in shared repos.
allowed-tools:
  - Bash
  - Read
hooks:
  PreToolUse:
    - matcher: "Bash"
      hooks:
        - type: command
          command: "bash ${CLAUDE_SKILL_DIR}/bin/check-careful.sh"
          statusMessage: "Checking for destructive commands..."
---

# /careful — Destructive Command Guardrails

Safety mode is now **active**. Every bash command will be checked for destructive
patterns before execution. If a match is found, you'll be warned and can choose
to proceed or cancel.

## What's protected

| Pattern | Example | Risk |
|---------|---------|------|
| `rm -rf` / `rm -r` / `rm --recursive` | `rm -rf /var/data` | Recursive delete |
| `DROP TABLE` / `DROP DATABASE` | `DROP TABLE users;` | Data loss |
| `TRUNCATE` | `TRUNCATE orders;` | Data loss |
| `DELETE FROM` (without WHERE) | `DELETE FROM users;` | Mass data loss |
| `git push --force` / `-f` | `git push -f origin main` | History rewrite |
| `git reset --hard` | `git reset --hard HEAD~3` | Uncommitted work loss |
| `git checkout .` / `git restore .` | `git checkout .` | Uncommitted work loss |
| `git clean -fd` | `git clean -fdx` | Untracked file deletion |
| `kubectl delete` | `kubectl delete pod` | Production impact |
| `docker rm -f` / `docker system prune` | `docker system prune -a` | Container/image loss |
| `terraform destroy` | `terraform destroy` | Infrastructure deletion |

## Safe exceptions

These patterns are allowed without warning:
- `rm -rf node_modules`, `.next`, `dist`, `__pycache__`, `.cache`, `build`, `.turbo`, `coverage`, `target`, `.gradle`

## How it works

The hook reads the command from stdin (JSON with `tool_input.command`), checks
against patterns, and returns `permissionDecision: "ask"` with a warning if
matched. You can always override and proceed.

To deactivate, end the conversation or start a new one. Hooks are session-scoped.
