---
argument-hint: <package-name>
description: Scaffold a new internal package following this project's conventions
---

Scaffold a new package named **$ARGUMENTS** under `internal/`.

Look at an existing package under `internal/` first and match its shape:

1. Create `internal/$ARGUMENTS/$ARGUMENTS.go` with a package doc comment
   explaining what it's for
2. Add the matching `_test.go` file in the same package (table-driven —
   see `.claude/rules/testing.md`)
3. Wire it up wherever packages get registered (check `internal/handler`
   or `cmd/server/main.go` for the pattern)
4. Don't invent a new layout — copy the closest existing example, and
   don't add a `pkg/` version unless this is genuinely meant to be
   imported outside this module
