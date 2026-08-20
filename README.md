# ccpst — Go backend template

A **Claude Code Project Structure Template** for Go services: an idiomatic
layout (`cmd/`, `internal/`, `pkg/`, colocated `_test.go`), a Makefile that
builds reproducible stamped binaries, a distroless Dockerfile, and a
`.claude/` directory wired up with rules, skills, subagents, commands and
hooks.

It runs on a clean checkout — no database, no code changes:

```
./scripts/setup.sh github.com/yourorg/your-project
make run                       # then: curl localhost:8080/healthz
```

## Layout

```
CLAUDE.md                Project memory, loaded every session
mise.toml                Pinned toolchain (Go, golangci-lint, …) + .env loading
go.mod                   Module definition (language floor: Go 1.24)
Makefile                 build / release / test / lint / vulncheck targets
.golangci.yml            Linter + formatter config (v2 schema)
.github/workflows/ci.yml Lint + test + e2e + vulncheck + build on every PR
.gitattributes           Forces LF on *.sh — a CRLF shebang breaks on Linux
.mcp.json                Team-shared MCP servers
.claude/                 See .claude/README.md for what goes where
  rules/                   go-review.md, testing.md (path-scoped), security.md
  skills/                  code-review, refactor, security-audit, test-writer
  agents/                  code-reviewer, devops-sre, security-auditor, test-writer
  commands/                /bootstrap, /deploy, /review, /test-all
  hooks/format-go.sh       gofmt + goimports, PostToolUse-triggered
  hooks/block-secret-commit.sh   PreToolUse guard on Bash, blocks secret-looking diffs
  plugins/my-plugin/       Plugin skeleton (.claude-plugin/plugin.json)
  workflows/               Multi-subagent fan-out jobs
cmd/server/
  main.go                  Entry point — wiring only, no business logic
  features.go              Registration point for build-tag-gated features
  feature_pprof.go         //go:build pprof — the one worked example
internal/
  buildinfo/               Link-time version stamp + compiled-in feature list
  config/                  Env-var config loading
  handler/                 HTTP handlers (+ colocated health_test.go)
  store/                   Store interface + in-memory default + Postgres stub
  middleware/              Logging + Recover (+ tests)
  auth/, model/, validate/ One example each
pkg/logger/                The one package meant to be importable elsewhere
test/e2e/                  Cross-package tests, gated behind the `e2e` build tag
scripts/                   setup.sh, deploy.sh, seed-db.sh, notify.sh
docs/                      architecture.md, api-reference.md, onboarding.md
```

## Getting started

1. Install [mise](https://mise.jdx.dev/getting-started.html) — it supplies
   the Go version and dev tools pinned in `mise.toml`
2. `./scripts/setup.sh github.com/yourorg/your-project` — installs the
   pinned toolchain, rewrites the module path across every import, sets
   exec bits on the hooks, creates `.env`, and verifies the build.
   Idempotent; without an argument it skips the rename
3. Fill in the `[placeholders]` in `CLAUDE.md`
4. `mise activate`, then `make run` and `curl localhost:8080/healthz`
   (or without activating: `mise exec -- make run`)
5. `make test` — the colocated examples should all pass on a clean checkout

Configuration is three environment variables, read in `internal/config`:
`PORT` (default `8080`), `LOG_LEVEL` (default `info`), and `DATABASE_URL`.
The last one is optional: leave it empty and the app runs against
`store.NewMemory()`, so nothing needs a database until you wire one up.

`GET /healthz` is the only route wired by default. It calls `Store.Ping` and
answers `200` with `{"data":{"status":"ok"}}` or `503` when the store is
unreachable — the generic `model.Response[T]` envelope every handler uses.

## Builds

One codebase, several binaries. What varies is either stamped in at link
time or selected at compile time — neither is runtime configuration, which
is the point: a build stamp you could override with an env var is useless
for tracing an incident back to a commit, and a debug endpoint gated by an
`if` still ships to production.

```
make build                     # static, stripped, -trimpath → bin/server
make build VERSION=v1.2.3      # release pipelines pass the tag they build
make build GOOS=linux GOARCH=amd64
make build TAGS=pprof          # compile in an optional feature
make build-debug               # pprof + debug symbols for delve — never ship
make release                   # the whole PLATFORMS matrix → dist/<os>-<arch>/
make version                   # build, then ask the binary what it is
```

**Version stamping.** `internal/buildinfo` holds three plain `string` vars
that the Makefile writes with `-ldflags -X` (constants can't be used — the
compiler folds them away and `-X` silently does nothing). Values come from
`git describe` / `rev-parse` / `log`, overridable per invocation. Outside a
repo the Makefile skips git entirely and `buildinfo` falls back to the VCS
stamp Go itself embeds via `debug.ReadBuildInfo`, so `go run` reports a real
commit too:

```
$ ./bin/server -version
version=v1.2.3 commit=2800a7471c34 built=2026-08-20T16:06:39+08:00 \
  go=go1.25.13 platform=linux/amd64 features=pprof
```

**Optional features.** A feature is a file guarded by `//go:build <tag>`
that appends to `featureHooks` and calls `buildinfo.AddFeature` from its
`init`. `cmd/server/feature_pprof.go` is the worked example: with
`TAGS=pprof` the debug endpoints are registered on the server's own mux
(not `http.DefaultServeMux`, which this server never serves); without it,
`net/http/pprof` is not in the binary at all. Because the feature list is
built from what actually linked, `-version` can't drift from reality.

`TAGS` also reaches `make test` and `make vet`, and CI builds the tagged
variant too — otherwise a break in a tagged file only surfaces when someone
needs a debug build, usually mid-incident.

**Reproducibility.** `-trimpath` removes local filesystem paths, `-s -w`
drops the symbol table and DWARF (~37% smaller here; stack traces are
unaffected), and `CGO_ENABLED=0` makes the binary static — which is what
lets the distroless runtime image work, since it ships no libc. `make
docker-build` passes the same version arguments through to the Dockerfile,
so an image and a laptop build of the same commit report the same string.

**Windows.** The Makefile assigns `SHELL := cmd.exe` there rather than
letting make choose, because make ignores an inherited `SHELL` on Windows
and falls back to cmd on its own — leaving `$(SHELL)` and reality
disagreeing, which is how a recipe ends up running `rm -rf` in a shell that
has no `rm`. Recipes are written to work under either shell; the handful of
genuine differences (delete commands, `%` escaping, executable paths) are
variables. Force POSIX recipes with `make <target> SHELL=/bin/sh`.

## Toolchain: `mise.toml` pins, `go.mod` floors

Two different questions, two different files — worth keeping straight:

- **`mise.toml`** pins the exact versions everyone *runs*: Go, golangci-lint,
  govulncheck, goimports. One `mise install` and a laptop matches CI
  (`jdx/mise-action` reads the same file). It also loads `.env` into the
  environment, which is what makes the `${VAR}` references in `.mcp.json`
  resolve — Claude Code expands those from the process environment and
  does not read `.env` itself.
- **`go.mod`'s `go` directive** is the *minimum language version* the code
  compiles with — not an instruction to use the newest toolchain. Keeping
  it low is deliberate; pinning it to the latest release costs you:
  1. **Linters lag by a release.** golangci-lint refuses a module targeting
     a Go newer than the one it was built with, so `make lint` stops working.
  2. **It forces a toolchain download** when the installed Go is older.
     Since Go 1.25 the distribution ships a trimmed `pkg/tool` (no
     `covdata`, `pprof`, `trace`, …) and builds those on demand — and
     `go test -cover` fails with `go: no such tool "covdata"` when the
     downloaded toolchain and the `go` on PATH are different versions.
     Pinning Go in `mise.toml` keeps them the same version, which is why
     the trimmed toolchain is a non-issue here.

So: raise `mise.toml` freely to stay current; raise `go.mod` only when you
actually use a language feature that requires it. The floor is 1.24 here
because `internal/handler/health_test.go` uses `t.Context()`.

## The `.claude/` directory

`.claude/README.md` covers the choice between the four mechanisms in
detail — rule vs. skill vs. subagent vs. command, and why the answer is
about context cost rather than which one describes the task better. Four
details are easy to get wrong:

- **Subagents are `.md`, not `.yml`** — `.claude/agents/*.md`
- **Plugin manifests are `.claude-plugin/plugin.json`** inside each
  plugin's own directory, not a project-wide `plugins/manifest.json`
- **There is no "PreCommit" hook event** — `.claude/hooks/block-secret-commit.sh`
  is a `PreToolUse` hook matched on the Bash tool
- **CLAUDE.md targets ~200 lines**, with `.claude/rules/` for splitting it
  up rather than letting it grow

Where a skill and a subagent exist for the same job (`code-review`,
`security-audit`, `test-writer`), **the skill holds the definition and the
subagent points at it** — one definition, two entry points. The same goes
for `/review`, which pre-injects `git diff` and defers to the skill.

Language-specific review content lives in `.claude/rules/go-review.md`
(scoped to `**/*.go`): `%w` wrapping, `errors.Is`, nil maps, `Unwrap()` on a
wrapped `ResponseWriter`. Keeping it there rather than inline is what lets
the review skill and subagent stay short — and why `test-writer` needs no
Go-specific text of its own, deferring to `.claude/rules/testing.md`.

## Adapting further

- **Router:** stdlib `net/http.ServeMux` (Go 1.22+ routing patterns) keeps
  the template dependency-free. Swap for `chi` or `gin` if you want built-in
  middleware chaining or param binding beyond what stdlib gives you.
- **Database:** `internal/store` ships the `Store` interface, a working
  in-memory implementation, and `NewPostgres` as a stub — wire up
  `database/sql` + `pgx`, or an ORM like `ent`/`gorm`. Set `DATABASE_URL`
  and `cmd/server` switches to it automatically. Keep the interface narrow;
  every method added is a method every fake has to grow.
- **Features:** copy `cmd/server/feature_pprof.go` for anything that should
  be present in some builds and absent — not merely disabled — in others.
- **`pkg/` vs `internal/`:** the Go team has never officially endorsed the
  `cmd/internal/pkg` layout — it's a popular community convention, not a
  spec. If nothing outside this repo will import this code, it's entirely
  fine to skip `pkg/` and put everything in `internal/`.

## Reference

- `.claude/` structure: https://code.claude.com/docs/en/claude-directory
- Hooks, skills, subagents, plugins, agent teams: same docs root,
  `.../hooks`, `.../skills`, `.../sub-agents`, `.../plugins-reference`,
  `.../agent-teams`
- Go standard project layout (community convention, not official):
  https://github.com/golang-standards/project-layout
