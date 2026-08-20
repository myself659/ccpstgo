package main

import (
	"log/slog"
	"net/http"
)

// featureHooks is how build-tagged files inject optional routes without this
// file (or main) knowing they exist. A file guarded by `//go:build pprof`
// appends to it from init; in a build without that tag the file is not
// compiled, the slice stays empty, and net/http/pprof never enters the
// binary at all — that is the point of doing this with tags rather than a
// runtime `if cfg.EnablePprof` check, which would ship the debug handlers to
// production either way.
var featureHooks []func(mux *http.ServeMux, log *slog.Logger)

func registerFeatures(mux *http.ServeMux, log *slog.Logger) {
	for _, hook := range featureHooks {
		hook(mux, log)
	}
}
