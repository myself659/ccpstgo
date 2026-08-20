// Package middleware holds HTTP middleware — functions that wrap a handler
// to add cross-cutting behavior (logging, auth, recovery, etc).
package middleware

import (
	"log/slog"
	"net/http"
	"time"
)

// Logging wraps next, logging each request's method, path, status, and
// duration after it completes.
func Logging(log *slog.Logger, next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		sw := &statusWriter{ResponseWriter: w}

		next.ServeHTTP(sw, r)

		log.Info("request",
			"method", r.Method,
			"path", r.URL.Path,
			"status", sw.Status(),
			"duration_ms", time.Since(start).Milliseconds(),
		)
	})
}

// statusWriter records the status code on its way through to the real
// ResponseWriter.
type statusWriter struct {
	http.ResponseWriter
	status      int
	wroteHeader bool
}

// Unwrap lets http.ResponseController reach the underlying writer.
//
// This method is the entire contract for wrapping a ResponseWriter in Go
// 1.20+. Without it, embedding above hides any optional interface the real
// writer implements — Flusher, Hijacker, ReaderFrom — so
// http.NewResponseController(w).Flush() returns ErrNotSupported and
// streaming responses (SSE, long-poll) silently buffer forever. Every
// wrapper in this package must have one.
func (w *statusWriter) Unwrap() http.ResponseWriter { return w.ResponseWriter }

func (w *statusWriter) WriteHeader(status int) {
	if w.wroteHeader {
		// net/http would log "superfluous WriteHeader"; don't let a second
		// call overwrite the status we already reported.
		return
	}
	w.status = status
	w.wroteHeader = true
	w.ResponseWriter.WriteHeader(status)
}

// Write implicitly commits a 200 if the handler never called WriteHeader,
// mirroring what net/http does, so Status() can't report 0.
func (w *statusWriter) Write(b []byte) (int, error) {
	if !w.wroteHeader {
		w.WriteHeader(http.StatusOK)
	}
	return w.ResponseWriter.Write(b)
}

// Status reports the code sent to the client. A handler that wrote nothing
// at all still yields 200, which is what net/http sends.
func (w *statusWriter) Status() int {
	if w.status == 0 {
		return http.StatusOK
	}
	return w.status
}
