// Package logger provides a thin, project-wide wrapper around log/slog.
// Import this for the level-from-string convenience below; slog.Default()
// works fine on its own if you don't need that.
package logger

import (
	"log/slog"
	"os"
)

// New returns a JSON-structured *slog.Logger at the given level
// ("debug", "info", "warn", "error" — anything else defaults to "info").
func New(level string) *slog.Logger {
	var lvl slog.Level
	switch level {
	case "debug":
		lvl = slog.LevelDebug
	case "warn":
		lvl = slog.LevelWarn
	case "error":
		lvl = slog.LevelError
	default:
		lvl = slog.LevelInfo
	}

	h := slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{Level: lvl})
	return slog.New(h)
}
