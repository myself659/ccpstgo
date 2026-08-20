package middleware

import (
	"errors"
	"log/slog"
	"net/http"
	"runtime/debug"
)

// Recover turns a panic in a handler into a 500 instead of letting it kill
// the request with no explanation.
//
// net/http already recovers panics per connection, but it does so silently
// from the application's point of view: the client sees a dropped
// connection, and nothing lands in your logs with the stack. This is the
// middleware every service ends up needing, so it ships before Logging in
// the chain does its work — wrap as Logging(log, Recover(log, mux)) so the
// recovered 500 is still recorded as a request.
func Recover(log *slog.Logger, next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		defer func() {
			rec := recover()
			if rec == nil {
				return
			}

			// ErrAbortHandler is the documented way for a handler to bail
			// out deliberately; net/http expects to see it, so pass it on
			// rather than converting it into a 500.
			if err, ok := rec.(error); ok && errors.Is(err, http.ErrAbortHandler) {
				panic(rec)
			}

			log.Error("panic recovered",
				"error", rec,
				"method", r.Method,
				"path", r.URL.Path,
				"stack", string(debug.Stack()),
			)

			// If the handler already started the response we cannot change
			// the status — writing again would only corrupt the body.
			if sw, ok := w.(*statusWriter); ok && sw.wroteHeader {
				return
			}
			http.Error(w, "internal server error", http.StatusInternalServerError)
		}()

		next.ServeHTTP(w, r)
	})
}
