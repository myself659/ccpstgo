---
paths:
  - "**/*.go"
---

# Go review rules

Loaded only when Claude is reading or writing Go code — the language-specific
half of `.claude/skills/code-review/references/checklist.md`, kept out of
CLAUDE.md so it costs no context on unrelated tasks.

## Errors
- Wrapped with `fmt.Errorf("doing X: %w", err)` at each layer boundary, and
  compared with `errors.Is` / `errors.As` — never string matching
- No swallowed errors: `_ = f()` needs a comment saying why it's safe
- `defer f.Close()` on a *writable* file discards the close error, which is
  where the write actually fails — capture it in a named return instead
- No `panic` for expected failures

## Concurrency
- Every goroutine has a way to exit; none outlives the request that started it
- `context.Context` is threaded through and actually checked, not accepted
  and ignored
- No `sync.Mutex`/`sync.WaitGroup` copied by value (pass pointers)
- Shared maps and slices have a defined owner or a lock

## nil and zero values
- A `nil` map read is fine, a write panics
- A `nil` slice appends fine — prefer `var s []T` over `s := []T{}`
- Typed nil in an interface is not `== nil`
- Distinguish "absent" from "zero" explicitly (pointer, `sql.Null*`, or an
  ok-flag), don't overload `0` / `""`

## HTTP
- A wrapped `http.ResponseWriter` must implement
  `Unwrap() http.ResponseWriter`, or Flusher/Hijacker are lost and streaming
  silently breaks — see `internal/middleware/logging.go`
- Response bodies closed (`defer resp.Body.Close()`); requests built with a
  context (`http.NewRequestWithContext`)
- Handlers depend on interfaces (`store.Store`), not concrete clients

## API surface
- New exported identifiers are worth exporting — `internal/` unless another
  module genuinely needs them
- Interfaces declared where they're consumed, not next to the implementation
- No grab-bag `utils`/`helpers` package
