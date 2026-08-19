//go:build e2e

// Package e2e holds tests that exercise the full HTTP stack, kept out of
// `go test ./...` via the e2e build tag so unit tests don't need a running
// server. Run with `make test-e2e`.
package e2e

import (
	"context"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/yourorg/my-project/internal/handler"
	"github.com/yourorg/my-project/internal/store"
)

func TestHealthEndpoint(t *testing.T) {
	log := slog.Default()
	st := store.NewMemory()
	defer st.Close()

	mux := http.NewServeMux()
	handler.Register(mux, log, st)

	srv := httptest.NewServer(mux)
	defer srv.Close()

	req, err := http.NewRequestWithContext(context.Background(), http.MethodGet, srv.URL+"/healthz", nil)
	if err != nil {
		t.Fatalf("failed to build request: %v", err)
	}

	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatalf("request failed: %v", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		t.Errorf("expected status %d, got %d", http.StatusOK, resp.StatusCode)
	}
}
