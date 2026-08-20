module github.com/yourorg/my-project

// This is the MINIMUM language version, not "use the newest toolchain" —
// a newer Go still builds it. The version everyone actually runs is pinned
// in mise.toml; keep that one current and this one low.
//
// Keep it at the oldest version the code actually needs, because a too-new
// directive has two real costs:
//
//  1. Linters lag by a release. golangci-lint refuses a module targeting a
//     Go newer than the one it was built with.
//  2. It forces GOTOOLCHAIN to download a toolchain when the installed Go
//     is older. Since Go 1.25 the distribution ships a trimmed pkg/tool
//     (no covdata, pprof, trace, ...) and builds those on demand, and
//     `go test -cover` breaks when the downloaded toolchain and the `go`
//     on PATH are different versions: `go: no such tool "covdata"`.
//
// 1.24 is the floor here because internal/handler/health_test.go uses
// t.Context() (added in 1.24). The non-test code only needs 1.22, for the
// ServeMux "GET /path" routing patterns.
go 1.24
