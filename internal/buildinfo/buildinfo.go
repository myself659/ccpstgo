// Package buildinfo carries the values stamped into the binary at link time
// and the list of features that were compiled into it.
//
// Nothing here is configuration: config.Config answers "how should this
// process behave?", buildinfo answers "what exactly is this binary?". The
// two are deliberately separate — a build stamp that could be overridden by
// an environment variable would be useless for tracing an incident back to
// a commit.
package buildinfo

import (
	"fmt"
	"runtime"
	"runtime/debug"
	"sort"
	"strings"
	"sync"
)

// Set at link time by the Makefile:
//
//	go build -ldflags "-X github.com/yourorg/my-project/internal/buildinfo.Version=v1.2.3"
//
// They must be plain string vars in a named package for -X to reach them:
// constants are folded away by the compiler and never appear in the symbol
// table, so -X silently does nothing to them.
var (
	Version = "dev"
	Commit  = "none"
	Date    = "unknown"
)

var (
	mu       sync.Mutex
	features []string
)

// AddFeature records an optional feature as present in this binary. Call it
// from the init of a build-tagged file, so the feature list is derived from
// what actually linked rather than from a hand-maintained table that drifts:
//
//	//go:build pprof
//	func init() { buildinfo.AddFeature("pprof") }
func AddFeature(name string) {
	mu.Lock()
	defer mu.Unlock()
	features = append(features, name)
}

// Features returns the compiled-in optional features, sorted.
func Features() []string {
	mu.Lock()
	defer mu.Unlock()

	out := append([]string(nil), features...)
	sort.Strings(out)
	return out
}

// Has reports whether name was compiled into this binary.
func Has(name string) bool {
	for _, f := range Features() {
		if f == name {
			return true
		}
	}
	return false
}

func init() {
	// `go build` with no -ldflags still knows the VCS revision, so a
	// plain `go run ./cmd/server` reports something better than "none".
	// Only fill gaps — an explicit -X always wins.
	bi, ok := debug.ReadBuildInfo()
	if !ok {
		return
	}

	// Only the commit we inferred here gets a -dirty suffix. A commit passed
	// with -X came from the build system, which already decided how to spell
	// a dirty tree (git describe --dirty), and must not be edited after.
	inferred := Commit == "none"

	for _, s := range bi.Settings {
		switch s.Key {
		case "vcs.revision":
			if Commit == "none" && s.Value != "" {
				Commit = shortCommit(s.Value)
			}
		case "vcs.time":
			if Date == "unknown" && s.Value != "" {
				Date = s.Value
			}
		case "vcs.modified":
			if s.Value == "true" && inferred {
				Commit += "-dirty"
			}
		}
	}
}

func shortCommit(c string) string {
	if len(c) > 12 {
		return c[:12]
	}
	return c
}

// String is the one-line form used by the -version flag and the startup log.
func String() string {
	feat := "none"
	if f := Features(); len(f) > 0 {
		feat = strings.Join(f, ",")
	}
	return fmt.Sprintf("version=%s commit=%s built=%s go=%s platform=%s/%s features=%s",
		Version, Commit, Date, runtime.Version(), runtime.GOOS, runtime.GOARCH, feat)
}
