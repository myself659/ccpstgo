#!/usr/bin/env bash
# Referenced by the Notification hook in .claude/settings.json.
#
# Hooks receive their payload as JSON on stdin — there is no
# $CLAUDE_NOTIFICATION environment variable. Read the message out of stdin
# the same way the other hooks in this repo do.
set -euo pipefail

message="$(jq -r '.message // empty')"
[ -n "$message" ] || exit 0

# Replace with a real webhook call, e.g.:
#   curl -s -X POST "$SLACK_WEBHOOK_URL" -H 'Content-type: application/json' \
#     --data "$(jq -n --arg t "$message" '{text: $t}')"
echo "[notify] $message"
