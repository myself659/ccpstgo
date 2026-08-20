#!/usr/bin/env bash
# PreToolUse hook, matched on the Bash tool (see .claude/settings.json).
# Fires before every Bash call; here we only act when the command is a git
# commit, and block it if the diff about to be committed looks like it
# contains a secret.
#
# There's no separate "pre-commit" hook event in Claude Code — this is what
# that pattern looks like in practice: a PreToolUse hook that inspects the
# command and only acts on the subset it cares about.
#
# This is a speed bump, not a secret scanner. It catches the common shapes
# below on added lines only. For real coverage run gitleaks or
# trufflehog in CI as well.

set -euo pipefail

input="$(cat)"
command="$(jq -r '.tool_input.command // empty' <<<"$input")"

case "$command" in
  *"git commit"*) ;;
  *) exit 0 ;;  # not a commit — nothing to check
esac

# `git commit -a` / `-am` stages tracked modifications at commit time, so
# the *currently* staged diff is not what will actually be committed —
# checking only `--cached` here is a hole you can drive a truck through.
# When -a/--all is present, widen the scan to tracked-but-unstaged changes.
#
# The regex matches -a inside a combined short flag (-am, -va) but not
# --amend, whose leading `--` can't be consumed by [A-Za-z]*.
if grep -Eq '(^|[[:space:]])-[A-Za-z]*a([A-Za-z]*)?([[:space:]]|$)|--all([[:space:]]|$)' <<<"$command"; then
  diff_range=(HEAD)          # staged + unstaged tracked changes
else
  diff_range=(--cached)      # staged only
fi

# Added lines only: pre-existing content isn't this commit's problem, and
# `+++ b/file` header lines would otherwise match on filenames.
#
# Both greps need -E. Without it, BRE reads `\+` as the GNU "one or more"
# quantifier rather than a literal plus, and `-v '^\+\+\+'` silently
# discards every added line — leaving nothing to scan.
added="$(git diff "${diff_range[@]}" -U0 | grep -E '^\+' | grep -Ev '^\+\+\+' || true)"

# An explicit opt-out, so a legitimate fixture doesn't push anyone into
# disabling the hook wholesale.
added="$(grep -v 'allowlist secret' <<<"$added" || true)"

# name<TAB>regex. Keep each one specific enough that a hit is worth reading.
patterns=(
  "PEM private key|BEGIN [A-Z ]*PRIVATE KEY"
  "AWS access key id|AKIA[0-9A-Z]{16}"
  "GitHub token|gh[pousr]_[A-Za-z0-9]{20,}"
  "GitHub fine-grained PAT|github_pat_[A-Za-z0-9_]{20,}"
  "Slack token|xox[baprs]-[A-Za-z0-9-]{10,}"
  # Quoted *or unquoted* value — the original only caught quoted ones, so
  # an unquoted `api_key=<12+ chars>` sailed straight through. (This very
  # comment would trip the rule, hence the marker: allowlist secret)
  "hardcoded credential|(api[_-]?key|secret|password|passwd|token)[[:space:]]*[:=][[:space:]]*[\"']?[A-Za-z0-9_/+-]{12,}"
)

for entry in "${patterns[@]}"; do
  name="${entry%%|*}"
  regex="${entry#*|}"
  if match="$(grep -EIim1 "$regex" <<<"$added")"; then
    echo "Blocked: the diff being committed looks like it contains a secret ($name)." >&2
    echo "  ${match:0:120}" >&2
    echo "Move it to .env (gitignored), or append an 'allowlist secret' comment if it is a fixture." >&2
    exit 2  # exit code 2 on PreToolUse blocks the tool call
  fi
done

# .env is gitignored, but `git add -f` defeats that.
if git diff "${diff_range[@]}" --name-only | grep -Eq '(^|/)\.env($|\.)'; then
  echo "Blocked: a .env file is in this commit. It is gitignored for a reason — unstage it." >&2
  exit 2
fi

exit 0
