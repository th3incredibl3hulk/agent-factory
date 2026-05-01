#!/usr/bin/env bash
# check-freeze.sh — PreToolUse hook for directory edit restriction
# Reads JSON from stdin, checks if file_path is within the freeze boundary.
# Returns JSON with permissionDecision: "allow" or "deny".

set -euo pipefail

STATE_DIR="${HOME}/.forge"
FREEZE_FILE="$STATE_DIR/freeze-dir.txt"

# No freeze active — allow everything
if [ ! -f "$FREEZE_FILE" ]; then
  echo '{"permissionDecision":"allow"}'
  exit 0
fi

FREEZE_DIR=$(cat "$FREEZE_FILE" 2>/dev/null || true)
if [ -z "$FREEZE_DIR" ]; then
  echo '{"permissionDecision":"allow"}'
  exit 0
fi

INPUT=$(cat)

# Extract file_path from tool input (Edit uses file_path, Write uses file_path)
FILE_PATH=$(echo "$INPUT" | grep -o '"file_path"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 | sed 's/"file_path"[[:space:]]*:[[:space:]]*"//;s/"$//' || true)

# Also check 'path' field (some tool versions use this)
if [ -z "$FILE_PATH" ]; then
  FILE_PATH=$(echo "$INPUT" | grep -o '"path"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 | sed 's/"path"[[:space:]]*:[[:space:]]*"//;s/"$//' || true)
fi

if [ -z "$FILE_PATH" ]; then
  echo '{"permissionDecision":"allow"}'
  exit 0
fi

# Resolve to absolute path
if [[ "$FILE_PATH" = /* ]]; then
  ABS_PATH="$FILE_PATH"
else
  ABS_PATH="$(pwd)/$FILE_PATH"
fi

# Normalize (remove ./ and ../ components)
ABS_PATH=$(cd "$(dirname "$ABS_PATH")" 2>/dev/null && echo "$(pwd)/$(basename "$ABS_PATH")" || echo "$ABS_PATH")

# Check if path starts with freeze directory
if [[ "$ABS_PATH" == ${FREEZE_DIR}* ]]; then
  echo '{"permissionDecision":"allow"}'
else
  FREEZE_JSON=$(echo "$FREEZE_DIR" | sed 's/"/\\"/g')
  FILE_JSON=$(echo "$FILE_PATH" | sed 's/"/\\"/g')
  echo "{\"permissionDecision\":\"deny\",\"message\":\"🧊 FROZEN: Edit blocked. '${FILE_JSON}' is outside the freeze boundary '${FREEZE_JSON}'. Run /unfreeze to remove the restriction.\"}"
fi
