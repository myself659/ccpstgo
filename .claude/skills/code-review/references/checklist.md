# Code review checklist

Stack-neutral on purpose. Language-specific traps live in
`.claude/rules/go-review.md`, which loads automatically when Claude is
looking at `.go` files — same split as `.claude/rules/testing.md`, and the
reason this file needs no edit if the project ever grows a second language.

## Correctness
- [ ] Edge cases handled: empty input, zero values, missing/absent fields,
      boundary values
- [ ] No off-by-one errors in loops or slicing
- [ ] Concurrent work has a defined owner, a way to stop, and a place its
      failures are reported
- [ ] Errors are handled at the layer that can do something about them —
      not swallowed, not logged-and-rethrown at every level

## Security
- [ ] User input validated/sanitized before use in queries or shell commands
- [ ] No secrets or credentials in the diff
- [ ] Auth checks present on new endpoints

## Maintainability
- [ ] Names describe intent, not implementation
- [ ] No copy-pasted logic that should be a shared function
- [ ] New exported functions have a comment explaining *why*

## Tests
- [ ] New behavior has a test
- [ ] Tests assert on behavior, not implementation details
- [ ] The test would actually fail if the behavior regressed
