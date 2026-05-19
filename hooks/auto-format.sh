#!/bin/bash
# ABOUTME: Post-tool hook that auto-formats files after every Edit or Write.
# ABOUTME: Uses the project's own prettier installation — no global dependency required.

INPUT=$(cat)
FILE=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null)

[ -z "$FILE" ] && exit 0
[ -f "$FILE" ] || exit 0

# Only format supported file types
case "$FILE" in
  *.ts|*.tsx|*.js|*.jsx|*.mjs|*.json|*.css|*.scss)
    ;;
  *)
    exit 0
    ;;
esac

# Find project root via git
PROJECT_ROOT=$(git -C "$(dirname "$FILE")" rev-parse --show-toplevel 2>/dev/null)
[ -z "$PROJECT_ROOT" ] && PROJECT_ROOT=$(dirname "$FILE")

# Use project-local prettier — never a global install
PRETTIER="$PROJECT_ROOT/node_modules/.bin/prettier"
[ -f "$PRETTIER" ] || exit 0

"$PRETTIER" --write "$FILE" 2>/dev/null

exit 0
