#!/usr/bin/env bash
# One-time initialization: turns this template into your project.
#
# Usage: ./scripts/setup.sh [module-path]
#   e.g. ./scripts/setup.sh github.com/acme/billing-api
#
# Idempotent — safe to re-run. Without an argument it skips the rename and
# just does the local dev setup (toolchain, deps, .env, exec bits).
set -euo pipefail

cd "$(dirname "$0")/.."

OLD_MODULE="github.com/yourorg/my-project"
NEW_MODULE="${1:-}"

echo "==> Making scripts and hooks executable"
# Set the bit in the index too, so it survives a fresh clone.
find scripts .claude -type f -name '*.sh' -exec chmod +x {} +
find scripts .claude -type f -name '*.sh' -print0 \
  | xargs -0 -r git update-index --chmod=+x 2>/dev/null || true

echo "==> Copying .env.example -> .env (if missing)"
[ -f .env ] || cp .env.example .env

# mise (mise.toml) pins the Go version and the dev tools. Everything below
# runs through `mise exec` so it uses those pinned versions rather than
# whatever happens to be on PATH.
RUN=()
if command -v mise >/dev/null 2>&1; then
  echo "==> Installing the pinned toolchain (mise.toml)"
  mise trust >/dev/null 2>&1 || true
  mise install
  RUN=(mise exec --)
else
  cat <<'EOF'
==> mise not found — falling back to the Go on your PATH

    mise.toml pins the Go version and dev tools (golangci-lint,
    govulncheck, goimports) so every machine and CI agree. Without it you
    need those installed by hand, and a Go older than go.mod's floor will
    trigger a toolchain download that breaks `go test -cover`.

    Install: https://mise.jdx.dev/getting-started.html
EOF
fi

if [ -n "$NEW_MODULE" ]; then
  CURRENT="$("${RUN[@]}" go list -m)"
  if [ "$CURRENT" = "$NEW_MODULE" ]; then
    echo "==> Module path already $NEW_MODULE — skipping rename"
  else
    echo "==> Renaming module $CURRENT -> $NEW_MODULE"
    "${RUN[@]}" go mod edit -module "$NEW_MODULE"
    # Rewrite every import of the old path. gofmt -r parses the file rather
    # than pattern-matching text, so it can't corrupt a string that merely
    # looks like the module path.
    mapfile -t gofiles < <(find . -type f -name '*.go' -not -path './.git/*')
    if [ ${#gofiles[@]} -gt 0 ]; then
      "${RUN[@]}" gofmt -w -r "\"$CURRENT\" -> \"$NEW_MODULE\"" "${gofiles[@]}"
    fi
    # Non-Go references (docs, Dockerfile comments, CI).
    grep -rl "$CURRENT" --exclude-dir=.git . 2>/dev/null \
      | xargs -r sed -i.bak "s|$CURRENT|$NEW_MODULE|g"
    find . -name '*.bak' -not -path './.git/*' -delete
  fi
else
  echo "==> No module path given; keeping $OLD_MODULE"
  echo "    (re-run as: ./scripts/setup.sh github.com/yourorg/your-project)"
fi

echo "==> Downloading dependencies"
"${RUN[@]}" go mod download
"${RUN[@]}" go mod tidy

echo "==> Verifying the build"
"${RUN[@]}" go build ./...

cat <<'EOF'

==> Done. Next:
    1. Fill in real values in .env
    2. Replace the [bracketed placeholders] in CLAUDE.md
    3. make run   # then: curl localhost:8080/healthz

    Run project commands through the pinned toolchain with either:
      mise activate    # once per shell, puts the pinned tools on PATH
      mise exec -- make test
EOF
