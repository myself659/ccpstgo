#!/usr/bin/env bash
# One-time initialization: turns this template into your project.
#
# Usage: ./scripts/setup.sh [module-path]
#   e.g. ./scripts/setup.sh github.com/acme/billing-api
#
# Idempotent — safe to re-run. Without an argument it skips the rename and
# just does the local dev setup (deps, .env, exec bits).
set -euo pipefail

cd "$(dirname "$0")/.."

OLD_MODULE="github.com/yourorg/my-project"
NEW_MODULE="${1:-}"

if [ -n "$NEW_MODULE" ]; then
  CURRENT="$(go list -m)"
  if [ "$CURRENT" = "$NEW_MODULE" ]; then
    echo "==> Module path already $NEW_MODULE — skipping rename"
  else
    echo "==> Renaming module $CURRENT -> $NEW_MODULE"
    go mod edit -module "$NEW_MODULE"
    # Rewrite every import of the old path. -l lists nothing here; we want
    # the in-place rewrite, and gofmt is the safe way to do it (it parses
    # the file rather than pattern-matching text).
    find . -type f -name '*.go' -not -path './.git/*' \
      -exec gofmt -w -r "\"$CURRENT\" -> \"$NEW_MODULE\"" {} +
    # Non-Go references (docs, Dockerfile comments, CI).
    grep -rl "$CURRENT" --exclude-dir=.git . 2>/dev/null \
      | xargs -r sed -i.bak "s|$CURRENT|$NEW_MODULE|g"
    find . -name '*.bak' -not -path './.git/*' -delete
  fi
else
  echo "==> No module path given; keeping $OLD_MODULE"
  echo "    (re-run as: ./scripts/setup.sh github.com/yourorg/your-project)"
fi

echo "==> Making scripts and hooks executable"
# Set the bit in the index too, so it survives a fresh clone.
find scripts .claude -type f -name '*.sh' -exec chmod +x {} +
find scripts .claude -type f -name '*.sh' -print0 \
  | xargs -0 -r git update-index --chmod=+x 2>/dev/null || true

echo "==> Downloading dependencies"
go mod download
go mod tidy

echo "==> Copying .env.example -> .env (if missing)"
[ -f .env ] || cp .env.example .env

echo "==> Verifying the build"
go build ./...

cat <<'EOF'

==> Done. Next:
    1. Fill in real values in .env
    2. Replace the [bracketed placeholders] in CLAUDE.md
    3. make run   # then: curl localhost:8080/healthz
EOF
