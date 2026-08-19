module github.com/yourorg/my-project

// This is the MINIMUM language version, not "use the newest toolchain" —
// a newer Go still builds it. Keep it at the oldest version the code
// actually needs (1.22 for the ServeMux "GET /path" routing patterns;
// 1.25 chosen for a modern floor), because bumping it to the very latest
// release locks out linters and analysis tools, which lag by a release.
go 1.25
