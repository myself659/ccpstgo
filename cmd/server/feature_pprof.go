//go:build pprof

package main

import (
	"log/slog"
	"net/http"
	"net/http/pprof"

	"github.com/yourorg/my-project/internal/buildinfo"
)

// Importing net/http/pprof for its side effects would register the handlers
// on http.DefaultServeMux, which this server never serves. Register them
// explicitly on our own mux instead.
func init() {
	buildinfo.AddFeature("pprof")

	featureHooks = append(featureHooks, func(mux *http.ServeMux, log *slog.Logger) {
		mux.HandleFunc("GET /debug/pprof/", pprof.Index)
		mux.HandleFunc("GET /debug/pprof/cmdline", pprof.Cmdline)
		mux.HandleFunc("GET /debug/pprof/profile", pprof.Profile)
		mux.HandleFunc("GET /debug/pprof/symbol", pprof.Symbol)
		mux.HandleFunc("GET /debug/pprof/trace", pprof.Trace)

		log.Warn("pprof endpoints enabled — do not expose this build publicly")
	})
}
