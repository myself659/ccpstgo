# my-project

> Scaffolded from **ccpst** (Claude Code Project Structure Template), Go
> backend variant. Replace every `[bracketed placeholder]` below, then
> delete this line.

## Stack

- Go 1.26, stdlib `net/http` (enhanced `ServeMux` — no router dependency
  unless the project outgrows it)
- [Database — e.g. Postgres via `database/sql` + `pgx`]
- [Deployment target — e.g. the included Dockerfile on Fly.io / ECS / GKE]

## Commands

- Run: `make run`
- Build: `make build` (static binary to `bin/server`)
- Test (full suite): `make test`
- Test (single package): `go test ./internal/validate/...`
- Test (single case): `go test ./internal/validate/... -run TestEmail/valid_email`
- Test (e2e): `make test-e2e`
- Lint: `make lint` (gofmt + go vet + golangci-lint)
- Vulnerability scan: `make vulncheck`

## Conventions

- Errors: return them, wrap with `fmt.Errorf("doing X: %w", err)` at each
  layer boundary, check with `errors.Is`/`errors.As` — never `panic` for
  expected failures
- Depend on interfaces at the point of use (see `store.Store`), not
  concrete types — keeps handlers testable without a real DB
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
