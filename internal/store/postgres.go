package store

import (
	"context"
	"errors"
	"fmt"
)

// ErrNotImplemented marks the Postgres implementation as a stub. Wire up
// database/sql + pgx (or ent/gorm) here and delete it.
var ErrNotImplemented = errors.New("store: postgres not implemented — wire up a real database client")

// NewPostgres will construct a real Store once a driver is wired up.
//
// The shape to aim for:
//
//	pool, err := pgxpool.New(ctx, dsn)
//	if err != nil {
//	    return nil, fmt.Errorf("connecting to postgres: %w", err)
//	}
//	return &Postgres{pool: pool}, nil
func NewPostgres(_ context.Context, dsn string) (Store, error) {
	if dsn == "" {
		return nil, fmt.Errorf("postgres: empty DSN")
	}
	return nil, ErrNotImplemented
}
