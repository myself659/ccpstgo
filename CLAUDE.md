# my-project

> Scaffolded from **ccpst** (Claude Code Project Structure Template), Go
> backend variant. Replace every `[bracketed placeholder]` below, then
> delete this line.

## Stack

- Go 1.24+, stdlib `net/http` (enhanced `ServeMux` — no router dependency
  unless the project outgrows it). The `go` directive in `go.mod` is a
  minimum, deliberately not pinned to the newest release — see the comment
  in `go.mod` for the two concrete things a too-new directive breaks
- Toolchain and dev tools are pinned in `mise.toml` (Go, golangci-lint,
  govulncheck, goimports). Run commands through `mise exec -- <cmd>`, or
  `mise activate` once per shell. `mise.toml` also loads `.env`, which is
  what makes the `${VAR}` references in `.mcp.json` resolve
- [Database — e.g. Postgres via `database/sql` + `pgx`]. Until one is
  wired up, `internal/store.NewMemory` backs the app so it runs on a
  clean checkout
- [Deployment target — e.g. the included Dockerfile on Fly.io / ECS / GKE]

## Commands

- First-time setup: `./scripts/setup.sh <module-path>` (installs the pinned
  toolchain via mise, renames the module, sets script exec bits, creates
  `.env`)
- Run: `make run`
- Build: `make build` — static binary (`CGO_ENABLED=0`, `-trimpath`) to
  `bin/server`, or `bin/server.exe` on Windows. Version/commit/date are
  stamped in with `-ldflags -X` into `internal/buildinfo`; `./bin/server
  -version` prints them. Cross-compile with
  `make build GOOS=linux GOARCH=amd64`, or `make release` for the whole
  `PLATFORMS` matrix into `dist/`
- Optional features are compiled in by build tag, not switched on at
  runtime: `make build TAGS=pprof`. Each tagged file calls
  `buildinfo.AddFeature`, so `-version` reports what actually linked.
  `make build-debug` is the pprof + debug-symbols variant — never ship it
- Test (full suite): `make test`
- Test (single package): `go test ./internal/validate/...`
- Test (single case): `go test ./internal/validate/... -run TestEmail/valid_email`
- Test (e2e): `make test-e2e`
- Lint: `make lint` — read-only (`fmt-check` + `go vet` + golangci-lint);
  safe in CI. `make fmt` is the one that rewrites files. Both formatters
  (gofmt + goimports) come from `.golangci.yml`'s `formatters:` section, so
  they're configured in one place
- Vulnerability scan: `make vulncheck`
- Also: `make tidy`, `make cover`, `make clean`

## Conventions

- Errors: return them, wrap with `fmt.Errorf("doing X: %w", err)` at each
  layer boundary, check with `errors.Is`/`errors.As` — never `panic` for
  expected failures
- Depend on interfaces at the point of use (`store.Store`, not `*sql.DB`) —
  `internal/handler` takes one and `health_test.go` passes a four-line fake;
  copy that shape for new handlers
- No grab-bag `utils`/`helpers` packages — name a package for what it does;
  if you can't, the function probably belongs next to its caller
- `internal/` for anything not meant to be imported by another module;
  `pkg/` only for what genuinely should be — see `docs/architecture.md`
- [Anything else specific to this project — naming, layering, package
  boundaries]

## Testing

- Tests live beside the code they test: `foo.go` -> `foo_test.go`, same
  package — not a `tests/` directory. Full convention in
  `.claude/rules/testing.md` (loaded automatically when a `_test.go` file
  is open)
- Cross-package/full-stack tests go in `test/e2e/`, behind the `e2e` build
  tag

## Git workflow

- [Branch naming — e.g. `type/short-description`]
- [Commit format — e.g. Conventional Commits]
- [PR requirements — required reviews, CI checks, merge strategy]

## Security & compliance

- Secrets live in `.env` (see `.env.example`), read via `internal/config`
  — never hardcoded, never committed
- `make vulncheck` (govulncheck) before any release; it's call-path aware,
  so it won't cry wolf over a CVE in code that's never reached
- [Auth requirements, regulated-data handling, dependency-approval process]

---

**Keep this file lean.** Claude Code loads it into every session as
guidance, not enforcement. Target well under ~200 lines; when something
only matters for certain files, or this file starts growing, split it into
`.claude/rules/<topic>.md` instead (optionally scoped with `paths:`
frontmatter) — see `.claude/rules/` for two examples already split out.
Run `/memory` to open and edit this file from inside a session.
