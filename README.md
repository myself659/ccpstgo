# ccpst — Go backend variant

The Go adaptation of **ccpst** (Claude Code Project Structure Template).
Same `.claude/` — it's stack-agnostic — with an idiomatic Go layout
underneath instead of the generic TypeScript one: `cmd/`, `internal/`,
`pkg/`, colocated `_test.go` files, a `Makefile`, and a distroless
Dockerfile.

## Layout

```
CLAUDE.md              Project memory, loaded every session
go.mod                  Module definition (language floor: Go 1.24)
Makefile                 run / build / test / lint / vulncheck targets
.golangci.yml            Linter config (v2 schema) for `make lint`
.github/workflows/ci.yml Lint + test + e2e + vulncheck + build on every PR
.gitattributes           Forces LF on *.sh — a CRLF shebang breaks on Linux
.mcp.json                Team-shared MCP servers (unchanged from the TS variant)
.claude/                 Unchanged in structure — see "What's identical" below
  hooks/format-go.sh       gofmt + goimports, PostToolUse-triggered
  hooks/block-secret-commit.sh   Same as the TS variant, language-agnostic
cmd/server/main.go       Entry point — wiring only, no business logic
internal/
  config/                 Env-var config loading
  handler/                HTTP handlers (+ colocated health_test.go)
  store/                  Store interface + in-memory default + Postgres stub
  auth/, model/, validate/, middleware/    One example each
pkg/logger/               The one package meant to be importable elsewhere
test/e2e/                 Cross-stack tests, gated behind the `e2e` build tag
scripts/setup.sh          One-time init: rename module, exec bits, .env
docs/, scripts/           Same shape as the TS variant, commands updated
```

## Getting started

1. Install Go 1.24+, confirm with `go version`
2. `./scripts/setup.sh github.com/yourorg/your-project` — rewrites the
   module path across every import, sets exec bits on the hooks, creates
   `.env`, and verifies the build
3. Fill in the `[placeholders]` in `CLAUDE.md`
4. `make run`, then `curl localhost:8080/healthz`
5. `make test` — the colocated examples
   (`internal/handler/health_test.go`, `internal/validate/validate_test.go`)
   should both pass on a clean checkout

`DATABASE_URL` is optional: leave it empty and the app runs against
`store.NewMemory()`, so nothing needs a database until you wire one up.

### Why `go 1.24` and not the newest release

The `go` directive is a *minimum language version*, not an instruction to
use the newest toolchain — a newer Go builds this fine. Pinning it to the
latest release costs you two concrete things:

1. **Linters lag by a release.** golangci-lint refuses a module targeting a
   Go newer than the one it was built with, so `make lint` stops working.
2. **It forces a toolchain download** when the locally installed Go is
   older. Since Go 1.25 the distribution ships a trimmed `pkg/tool` (no
   `covdata`, `pprof`, `trace`, …), building those on demand instead — and
   `go test -cover` fails with `go: no such tool "covdata"` when the
   downloaded toolchain and the `go` on your PATH are different versions.

Raise the directive when you actually use a feature that needs it, and
keep your installed Go at or above it.

## What's identical to the TypeScript variant

Everything under `.claude/` keeps the same structure and the same
corrections from the original cheat sheet this template is based on —
worth restating since they're easy to miss if you only skim one variant:

- **Subagents are `.md`, not `.yml`** — `.claude/agents/*.md`
- **Plugin manifests are `.claude-plugin/plugin.json`** inside each
  plugin's own directory, not a project-wide `plugins/manifest.json`
- **No separate "PreCommit" hook event** — `.claude/hooks/block-secret-commit.sh`
  is a `PreToolUse` hook matched on the Bash tool, not a dedicated event
- **CLAUDE.md target is ~200 lines**, with `.claude/rules/` for splitting
  it up — not the 500-line figure on the original image

Full source list: `code.claude.com/docs/en/claude-directory`,
`.../hooks`, `.../skills`, `.../sub-agents`, `.../plugins-reference`,
`.../agent-teams`.

## What changed for Go

| TypeScript variant | Go variant | Why |
|---|---|---|
| `src/services/api.ts` | `internal/handler/` | Go convention names the HTTP layer "handler," not "service" |
| `src/services/auth.ts` | `internal/auth/` | — |
| `src/services/database.ts` | `internal/store/` | "store" is the more common Go name for the persistence layer |
| `src/utils/logger.ts` | `pkg/logger/` (wraps stdlib `log/slog`) | Go has a structured logger in stdlib now — no need to hand-roll one |
| `src/utils/validators.ts` | `internal/validate/` | — |
| `src/utils/helpers.ts` | *(dropped)* | Grab-bag "helpers" packages are a known Go anti-pattern; put a small function next to its one caller instead |
| `src/components/*` | *(dropped)* | Was a frontend (React-style) concept; this variant is backend-only |
| `src/types/index.ts` | `internal/model/` | Includes a generic `Response[T any]` alongside a concrete example — Go's had generics since 1.18 |
| `tests/{unit,integration,e2e}/` | colocated `_test.go` + `test/e2e/` | Go idiom is tests beside the code; only cross-cutting tests get their own top-level dir |
| `package.json`, `tsconfig.json` | `go.mod`, `Makefile`, `.golangci.yml` | — |
| Dockerfile (copy `node_modules`) | Dockerfile (static binary → distroless) | Go compiles to one binary; the runtime image doesn't need a language runtime at all |
| `prettier` in the PostToolUse hook | `gofmt` + `goimports` (`.claude/hooks/format-go.sh`) | — |
| `scripts/*.sh` running `npm install` / `npm run build` | `setup.sh` renames the module and sets exec bits; `deploy.sh` gates on lint+test then builds an image | These were the last TypeScript leftovers in the tree |

`.claude/agents/test-writer.md` and `.claude/skills/test-writer/SKILL.md`
needed **no changes** — they already deferred testing-style specifics to
`.claude/rules/testing.md` rather than hardcoding them, so updating that
one rules file was enough. That's the reason to put convention detail in
`rules/` instead of inline in an agent/skill in the first place.

## Adapting further

- **Router:** stdlib `net/http.ServeMux` (Go 1.22+) is used here to keep
  the template dependency-free. Swap for `chi` or `gin` if you want
  built-in middleware chaining or param binding beyond what stdlib gives you.
- **Database:** `internal/store` ships the `Store` interface, a working
  in-memory implementation (so a clean checkout runs and tests without a
  database), and `NewPostgres` as a stub — wire up `database/sql` + `pgx`,
  or an ORM like `ent`/`gorm`, depending on how much you want the database
  to drive your types vs. the reverse. Set `DATABASE_URL` and
  `cmd/server` switches to it automatically.
- **`pkg/` vs `internal/`:** the Go team has never officially endorsed the
  `cmd/internal/pkg` layout — it's a popular community convention, not a
  spec. If nothing outside this repo will import this code, it's entirely
  fine to skip `pkg/` and put everything in `internal/`.

## Reference

- `.claude/` structure: https://code.claude.com/docs/en/claude-directory
- Go standard project layout (community convention, not official):
  https://github.com/golang-standards/project-layout
- Go 1.26 release notes: https://go.dev/blog/go1.26