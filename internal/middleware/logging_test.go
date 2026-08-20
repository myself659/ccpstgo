package middleware

import (
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"testing"
)

func discardLogger() *slog.Logger {
	return slog.New(slog.NewTextHandler(io.Discard, nil))
}

func TestLoggingRecordsStatus(t *testing.T) {
	tests := []struct {
		name    string
		handler http.HandlerFunc
		want    int
	}{
		{
			name:    "explicit status",
			handler: func(w http.ResponseWriter, _ *http.Request) { w.WriteHeader(http.StatusTeapot) },
			want:    http.StatusTeapot,
		},
		{
			name:    "write without WriteHeader implies 200",
			handler: func(w http.ResponseWriter, _ *http.Request) { _, _ = w.Write([]byte("hi")) },
			want:    http.StatusOK,
		},
		{
			name:    "handler writes nothing",
			handler: func(http.ResponseWriter, *http.Request) {},
			want:    http.StatusOK,
		},
		{
			name: "second WriteHeader does not override the first",
			handler: func(w http.ResponseWriter, _ *http.Request) {
				w.WriteHeader(http.StatusNotFound)
				w.WriteHeader(http.StatusOK)
			},
			want: http.StatusNotFound,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			rec := httptest.NewRecorder()
			req := httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/", nil)

			Logging(discardLogger(), tt.handler).ServeHTTP(rec, req)

			if rec.Code != tt.want {
				t.Errorf("status = %d, want %d", rec.Code, tt.want)
			}
		})
	}
}

// TestLoggingPreservesFlusher is the regression test for the Unwrap method.
// http.ResponseController walks Unwrap() to find the real writer; drop that
// method from statusWriter and this fails with ErrNotSupported, which is
// exactly how streaming responses break behind a logging middleware.
func TestLoggingPreservesFlusher(t *testing.T) {
	var flushErr error
	h := http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		_, _ = w.Write([]byte("chunk"))
		flushErr = http.NewResponseController(w).Flush()
	})

	rec := httptest.NewRecorder()
	req := httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/", nil)

	Logging(discardLogger(), h).ServeHTTP(rec, req)

	if flushErr != nil {
		t.Fatalf("Flush through the wrapper failed: %v (statusWriter is missing Unwrap)", flushErr)
	}
	if !rec.Flushed {
		t.Error("expected the underlying recorder to have been flushed")
	}
}
