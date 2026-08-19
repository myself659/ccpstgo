// Package handler wires HTTP routes to their implementations.
package handler

import (
	"encoding/json"
	"log/slog"
	"net/http"

	"github.com/yourorg/my-project/internal/model"
	"github.com/yourorg/my-project/internal/store"
)

// Register attaches all routes to mux.
//
// Dependencies arrive as interfaces (store.Store, not *store.Postgres) so
// every handler below can be tested against a fake — see health_test.go.
func Register(mux *http.ServeMux, log *slog.Logger, st store.Store) {
	mux.HandleFunc("GET /healthz", handleHealth(log, st))
	// mux.HandleFunc("GET /api/widgets", handleListWidgets(log, st))
	// add real routes here as they're built
}

// healthStatus is the payload carried inside model.Response.
type healthStatus struct {
	Status string `json:"status"`
}

func handleHealth(log *slog.Logger, st store.Store) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if err := st.Ping(r.Context()); err != nil {
			log.Error("health check failed", "error", err)
			writeJSON(w, http.StatusServiceUnavailable, model.Response[healthStatus]{
				Data:  healthStatus{Status: "unavailable"},
				Error: "datastore unreachable",
			})
			return
		}

		log.Debug("health check ok")
		writeJSON(w, http.StatusOK, model.Response[healthStatus]{
			Data: healthStatus{Status: "ok"},
		})
	}
}

// writeJSON is the single place responses get serialized, so status code
// and Content-Type can't drift apart across handlers.
func writeJSON[T any](w http.ResponseWriter, status int, body model.Response[T]) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(body)
}
