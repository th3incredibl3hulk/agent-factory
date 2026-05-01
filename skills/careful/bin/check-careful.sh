#!/usr/bin/env bash
# check-careful.sh — PreToolUse hook for destructive command detection
# Reads JSON from stdin, checks tool_input.command for dangerous patterns.
# Returns JSON with permissionDecision: "allow" or "ask".

set -euo pipefail

INPUT=$(cat)
COMMAND=$(echo "$INPUT" | grep -o '"command"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 | sed 's/"command"[[:space:]]*:[[:space:]]*"//;s/"$//' || true)

if [ -z "$COMMAND" ]; then
  echo '{"permissionDecision":"allow"}'
  exit 0
fi

# Normalize: lowercase for pattern matching
CMD_LOWER=$(echo "$COMMAND" | tr '[:upper:]' '[:lower:]')

# Safe exceptions — common dev cleanup targets
SAFE_TARGETS="node_modules|\.next|dist|__pycache__|\.cache|build|\.turbo|coverage|target|\.gradle|\.pytest_cache|\.mypy_cache|\.tox|\.eggs"
if echo "$CMD_LOWER" | grep -qE "rm\s+(-[a-zA-Z]*r[a-zA-Z]*\s+|--recursive\s+)($SAFE_TARGETS)(/|$|\s|\")" 2>/dev/null; then
  echo '{"permissionDecision":"allow"}'
  exit 0
fi

# Destructive patterns
WARN=""

# File deletion
echo "$CMD_LOWER" | grep -qE 'rm\s+(-[a-zA-Z]*r|--recursive)' && WARN="Recursive file deletion (rm -r)"

# SQL destructive
echo "$CMD_LOWER" | grep -qE 'drop\s+(table|database|schema|index)' && WARN="SQL DROP operation"
echo "$CMD_LOWER" | grep -qE 'truncate\s' && WARN="SQL TRUNCATE operation"
echo "$CMD_LOWER" | grep -qE 'delete\s+from\s+[a-z]' && {
  echo "$CMD_LOWER" | grep -qE 'where\s' || WARN="DELETE FROM without WHERE clause"
}

# Git destructive
echo "$CMD_LOWER" | grep -qE 'git\s+push\s+(-[a-zA-Z]*f|--force)\b' && WARN="Git force push (rewrites history)"
echo "$CMD_LOWER" | grep -qE 'git\s+reset\s+--hard' && WARN="Git reset --hard (loses uncommitted changes)"
echo "$CMD_LOWER" | grep -qE 'git\s+(checkout|restore)\s+\.' && WARN="Git checkout/restore . (discards all uncommitted changes)"
echo "$CMD_LOWER" | grep -qE 'git\s+clean\s+-[a-zA-Z]*[fd]' && WARN="Git clean (deletes untracked files)"

# Container/infra destructive
echo "$CMD_LOWER" | grep -qE 'kubectl\s+delete' && WARN="kubectl delete (production impact)"
echo "$CMD_LOWER" | grep -qE 'docker\s+(rm|rmi|system\s+prune)' && WARN="Docker removal operation"
echo "$CMD_LOWER" | grep -qE 'terraform\s+destroy' && WARN="Terraform destroy (infrastructure deletion)"

if [ -n "$WARN" ]; then
  # Escape for JSON
  WARN_JSON=$(echo "$WARN" | sed 's/"/\\"/g')
  echo "{\"permissionDecision\":\"ask\",\"message\":\"⚠️  CAREFUL: ${WARN_JSON}. Command: $(echo "$COMMAND" | head -c 120 | sed 's/"/\\"/g'). Proceed?\"}"
else
  echo '{"permissionDecision":"allow"}'
fi
