---
paths:
  - "**/*_test.go"
---

# Testing rules

Loaded only when Claude is reading or writing a test file — kept out of
CLAUDE.md so it doesn't cost context on every other task.

- Table-driven tests for anything with more than one meaningful case —
  see `internal/validate/validate_test.go` for the shape
- Test files live beside the code they test (`foo.go` -> `foo_test.go`,
  same package) — that's the Go idiom, not a `tests/` directory
- Use `t.Run(name, ...)` subtests so failures point at a specific case
- Cross-package or full-stack tests go in `test/e2e/`, gated behind the
  `e2e` build tag so `go test ./...` never needs a live server or database
- Name assertions after behavior, not implementation: `TestEmail_RejectsMissingAt`
  over `TestEmailRegex`
