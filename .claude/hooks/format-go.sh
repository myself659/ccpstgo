#!/usr/bin/env bash
# PostToolUse hook, matched on Edit|Write (see .claude/settings.json).
# Formats the file Claude just touched — but only if it's a .go file, since
# gofmt/goimports don't know what to do with anything else.
set -euo pipefail

input="$(cat)"
file="$(echo "$input" | jq -r '.tool_input.file_path // empty')"

case "$file" in
  *.go)
    gofmt -w "$file"
    if command -v goimports >/dev/null 2>&1; then
      goimports -w "$file"
    fi
    ;;
esac
