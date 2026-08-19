// Package store handles persistence. This is a minimal interface plus a
// stub constructor — wire up database/sql, pgx, or an ORM depending on
// what the project needs, and have NewPostgres return a real
// implementation of Store.
package store

import (
	"context"
	"errors"
)

var ErrNotImplemented = errors.New("store: not implemented — wire up a real database client")

// Store is the persistence interface handlers depend on. Depending on an
// interface here, not a concrete *sql.DB, keeps handlers testable with a
// fake.
type Store interface {
	Ping(ctx context.Context) error
}

// NewPostgres will construct a real Store once a driver is wired up.
func NewPostgres(_ context.Context, _ string) (Store, error) {
	return nil, ErrNotImplemented
}
