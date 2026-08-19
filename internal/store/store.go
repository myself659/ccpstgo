// Package store handles persistence.
//
// Handlers depend on the Store interface declared here, never on a
// concrete *sql.DB — that's what makes them testable with a fake (see
// internal/handler/health_test.go) and what lets the process start with
// the in-memory implementation before a real database exists.
package store

import (
	"context"
	"errors"
	"sync"
)

// ErrClosed is returned by a Store whose Close has already been called.
var ErrClosed = errors.New("store: already closed")

// Store is the persistence interface handlers depend on. Keep it narrow —
// add methods as handlers actually need them, so fakes stay cheap to write.
type Store interface {
	// Ping reports whether the backing datastore is reachable.
	Ping(ctx context.Context) error
	// Close releases any resources held by the store.
	Close() error
}

// Memory is a dependency-free Store used when no DATABASE_URL is
// configured. It keeps `make run` and the test suite working on a clean
// checkout; swap in NewPostgres once a real database is wired up.
type Memory struct {
	mu     sync.RWMutex
	closed bool
}

// NewMemory returns an in-process Store that is always reachable.
func NewMemory() *Memory { return &Memory{} }

func (m *Memory) Ping(ctx context.Context) error {
	m.mu.RLock()
	defer m.mu.RUnlock()
	if m.closed {
		return ErrClosed
	}
	return ctx.Err()
}

func (m *Memory) Close() error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.closed = true
	return nil
}
