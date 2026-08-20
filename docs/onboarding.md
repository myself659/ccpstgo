# Onboarding

## First hour

1. Confirm your Go toolchain satisfies `go.mod` (`go version` — the
   directive is a 1.24 floor; anything newer works too). Prefer a locally
   installed Go at or above that floor: if yours is older, `GOTOOLCHAIN`
   downloads one, and a downloaded toolchain that differs from the `go` on
   your PATH makes `go test -cover` fail with `no such tool "covdata"`
2. Run `./scripts/setup.sh github.com/yourorg/your-project` — renames the
   module, sets exec bits on the hooks, and creates `.env` from the example
3. Fill in real values in `.env` (`DATABASE_URL` can stay empty; the app
   falls back to the in-memory store)
4. `make run` — confirm the server starts, `curl localhost:8080/healthz`
5. `make test` — confirm the suite passes on a clean checkout
6. Read `CLAUDE.md` and skim `.claude/rules/` — that's the project's
   working agreement, for you and for Claude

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
