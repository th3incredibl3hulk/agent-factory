---
name: unfreeze
version: 1.0.0
description: >
  Remove directory edit restrictions set by /freeze. Use when: "unfreeze",
  "remove restriction", "unlock edits", or when done debugging a scoped area.
---

# /unfreeze — Remove Edit Restrictions

```bash
STATE_DIR="${HOME}/.forge"
if [ -f "$STATE_DIR/freeze-dir.txt" ]; then
  PREV=$(cat "$STATE_DIR/freeze-dir.txt")
  rm "$STATE_DIR/freeze-dir.txt"
  echo "Freeze removed. Was restricted to: $PREV"
  echo "All directories are now editable."
else
  echo "No freeze was active."
fi
```

Edits are no longer restricted. All directories are now writable.
