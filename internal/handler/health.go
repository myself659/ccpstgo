// Package handler wires HTTP routes to their implementations.
package handler

import (
	"encoding/json"
	"log/slog"
	"net/http"
)

// Register attaches all routes to mux.
func Register(mux *http.ServeMux, log *slog.Logger) {
	mux.HandleFunc("GET /healthz", handleHealth(log))
	// mux.HandleFunc("GET /api/widgets", handleListWidgets(log, store))
	// add real routes here as they're built
}

func handleHealth(log *slog.Logger) func(http.ResponseWriter, *http.Request) {
	return func(w http.ResponseWriter, r *http.Request) {
		log.Debug("health check")
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		_ = json.NewEncoder(w).Encode(map[string]string{"status": "ok"})
	}
}
