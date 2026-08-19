# ccpst — Go backend variant

The Go adaptation of **ccpst** (Claude Code Project Structure Template).
Same `.claude/` — it's stack-agnostic — with an idiomatic Go layout
underneath instead of the generic TypeScript one: `cmd/`, `internal/`,
`pkg/`, colocated `_test.go` files, a `Makefile`, and a distroless
Dockerfile.

## Layout

```
CLAUDE.md              Project memory, loaded every session
go.mod                  Module definition (target: Go 1.26)
Makefile                 run / build / test / lint / vulncheck targets
.golangci.yml            Linter config for `make lint`
.mcp.json                Team-shared MCP servers (unchanged from the TS variant)
.claude/                 Unchanged in structure — see "What's identical" below
  hooks/format-go.sh       gofmt + goimports, PostToolUse-triggered
  hooks/block-secret-commit.sh   Same as the TS variant, language-agnostic
cmd/server/main.go       Entry point — wiring only, no business logic
internal/
  config/                 Env-var config loading
  handler/                HTTP handlers (+ colocated health_test.go)
  auth/, store/, model/, validate/, middleware/    One example each
pkg/logger/               The one package meant to be importable elsewhere
test/e2e/                 Cross-stack tests, gated behind the `e2e` build tag
docs/, scripts/           Same shape as the TS variant, commands updated
```

## Getting started

1. Install Go 1.26+, confirm with `go version`
2. Fill in the `[placeholders]` in `CLAUDE.md`
3. Copy `.env.example` → `.env`
4. `make run`, then `curl localhost:8080/healthz`
5. `make test` — the two colocated examples
   (`internal/handler/health_test.go`, `internal/validate/validate_test.go`)
   should both pass on a clean checkout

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

`.claude/agents/test-writer.md` and `.claude/skills/test-writer/SKILL.md`
needed **no changes** — they already deferred testing-style specifics to
`.claude/rules/testing.md` rather than hardcoding them, so updating that
one rules file was enough. That's the reason to put convention detail in
`rules/` instead of inline in an agent/skill in the first place.

## Adapting further

- **Router:** stdlib `net/http.ServeMux` (Go 1.22+) is used here to keep
  the template dependency-free. Swap for `chi` or `gin` if you want
  built-in middleware chaining or param binding beyond what stdlib gives you.
- **Database:** `internal/store/postgres.go` is an interface plus a stub —
  wire up `database/sql` + `pgx`, or an ORM like `ent`/`gorm`, depending on
  how much you want the database to drive your types vs. the reverse.
- **`pkg/` vs `internal/`:** the Go team has never officially endorsed the
  `cmd/internal/pkg` layout — it's a popular community convention, not a
  spec. If nothing outside this repo will import this code, it's entirely
  fine to skip `pkg/` and put everything in `internal/`.

## Reference

- `.claude/` structure: https://code.claude.com/docs/en/claude-directory
- Go standard project layout (community convention, not official):
  https://github.com/golang-standards/project-layout
- Go 1.26 release notes: https://go.dev/blog/go1.26
