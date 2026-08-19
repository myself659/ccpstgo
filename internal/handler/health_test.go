package handler

import (
	"context"
	"encoding/json"
	"errors"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/yourorg/my-project/internal/model"
)

// fakeStore is why handlers depend on store.Store rather than a concrete
// type: the whole persistence layer collapses to four lines in a test.
type fakeStore struct{ pingErr error }

func (f fakeStore) Ping(context.Context) error { return f.pingErr }
func (f fakeStore) Close() error               { return nil }

func TestHandleHealth(t *testing.T) {
	tests := []struct {
		name       string
		pingErr    error
		wantStatus int
		wantBody   string
	}{
		{"datastore reachable", nil, http.StatusOK, "ok"},
		{"datastore down", errors.New("connection refused"), http.StatusServiceUnavailable, "unavailable"},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			log := slog.New(slog.NewTextHandler(io.Discard, nil))
			h := handleHealth(log, fakeStore{pingErr: tt.pingErr})

			req := httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/healthz", nil)
			rec := httptest.NewRecorder()

			h(rec, req)

			if rec.Code != tt.wantStatus {
				t.Fatalf("status = %d, want %d", rec.Code, tt.wantStatus)
			}

			if ct := rec.Header().Get("Content-Type"); ct != "application/json" {
				t.Errorf("Content-Type = %q, want %q", ct, "application/json")
			}

			var body model.Response[healthStatus]
			if err := json.NewDecoder(rec.Body).Decode(&body); err != nil {
				t.Fatalf("decoding response body: %v", err)
			}

			if body.Data.Status != tt.wantBody {
				t.Errorf("data.status = %q, want %q", body.Data.Status, tt.wantBody)
			}

			if tt.pingErr != nil && body.Error == "" {
				t.Error("expected a non-empty error field when the datastore is down")
			}
		})
	}
}
