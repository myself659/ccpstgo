package main

import (
	"context"
	"errors"
	"flag"
	"fmt"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/yourorg/my-project/internal/buildinfo"
	"github.com/yourorg/my-project/internal/config"
	"github.com/yourorg/my-project/internal/handler"
	"github.com/yourorg/my-project/internal/middleware"
	"github.com/yourorg/my-project/internal/store"
	"github.com/yourorg/my-project/pkg/logger"
)

// main stays a three-liner so that every deferred cleanup in run() actually
// executes — os.Exit skips defers, so it must not appear anywhere else.
func main() {
	if err := run(); err != nil {
		slog.Error("fatal", "error", err)
		os.Exit(1)
	}
}

func run() error {
	// Parsed before config so that `server -version` works on a machine with
	// no .env and no database — the flag exists to answer "what am I
	// running?", which must not depend on the process being runnable.
	showVersion := flag.Bool("version", false, "print build information and exit")
	flag.Parse()

	if *showVersion {
		fmt.Println(buildinfo.String())
		return nil
	}

	cfg, err := config.Load()
	if err != nil {
		return fmt.Errorf("loading config: %w", err)
	}

	log := logger.New(cfg.LogLevel)

	st, err := newStore(cfg, log)
	if err != nil {
		return fmt.Errorf("opening store: %w", err)
	}
	defer func() {
		if err := st.Close(); err != nil {
			log.Error("closing store", "error", err)
		}
	}()

	mux := http.NewServeMux()
	handler.Register(mux, log, st)
	registerFeatures(mux, log)

	srv := &http.Server{
		Addr: ":" + cfg.Port,
		// Recover sits inside Logging so a recovered panic is still logged
		// as a request, with status 500 rather than a dropped connection.
		Handler:           middleware.Logging(log, middleware.Recover(log, mux)),
		ReadHeaderTimeout: 5 * time.Second,
	}

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	serverErr := make(chan error, 1)
	go func() {
		log.Info("server starting", "port", cfg.Port, "build", buildinfo.String())
		if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			serverErr <- err
			return
		}
		serverErr <- nil
	}()

	select {
	case err := <-serverErr:
		return err
	case <-ctx.Done():
		log.Info("shutting down")

		shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()

		if err := srv.Shutdown(shutdownCtx); err != nil {
			return fmt.Errorf("graceful shutdown: %w", err)
		}
		return nil
	}
}

// newStore picks the real implementation when a DSN is configured and the
// in-memory one otherwise, so a clean checkout runs without a database.
func newStore(cfg config.Config, log *slog.Logger) (store.Store, error) {
	if cfg.DatabaseURL == "" {
		log.Warn("DATABASE_URL not set — using the in-memory store")
		return store.NewMemory(), nil
	}
	return store.NewPostgres(context.Background(), cfg.DatabaseURL)
}
