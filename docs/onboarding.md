# Onboarding

## First hour

1. Install [mise](https://mise.jdx.dev/getting-started.html) — it provides
   the Go version and dev tools this repo pins in `mise.toml`, so you don't
   have to match them by hand
2. Run `./scripts/setup.sh github.com/yourorg/your-project` — installs the
   pinned toolchain, renames the module, sets exec bits on the hooks, and
   creates `.env` from the example
3. Fill in real values in `.env` (`DATABASE_URL` can stay empty; the app
   falls back to the in-memory store)
4. `mise activate` (once per shell), then `make run` — confirm the server
   starts, `curl localhost:8080/healthz`. Without activating, prefix
   commands: `mise exec -- make run`
5. `make test` — confirm the suite passes on a clean checkout
6. Read `CLAUDE.md` and skim `.claude/rules/` — that's the project's
   working agreement, for you and for Claude

If you skip mise, make sure your installed Go is **at or above** go.mod's
floor. If it is older, the go command downloads a toolchain to make up the
difference, and a downloaded toolchain that differs from the `go` on your
PATH makes `go test -cover` fail with `no such tool "covdata"`.

## Working with Claude Code in this repo

- `/review`, `/deploy`, `/test-all`, `/bootstrap` are the project's slash
  commands — see `.claude/commands/`
- Skills in `.claude/skills/` activate automatically when the task matches;
  you don't need to remember to invoke them
- `/init` regenerates a starting `CLAUDE.md` by reading the codebase, if
  you ever need to rebuild it from scratch
- Long session getting sluggish or the context meter climbing? `/compact`
  summarizes and keeps going; `/clear` starts clean when you're switching
  tasks entirely. Claude Code also auto-compacts before you hit the hard
  limit, so neither is usually urgent — they're for when you want to do it
  on your own terms
- `/cost` shows what a session has spent; `--resume` replays a past session
