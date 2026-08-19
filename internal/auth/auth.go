// Package auth handles session validation. Wire this up to your real auth
// provider (OAuth, JWT, session store, etc).
package auth

import "time"

type Session struct {
	UserID    string
	ExpiresAt time.Time
}

// Valid reports whether the session exists and hasn't expired. A method on
// the type, rather than a standalone predicate function — the idiomatic Go
// shape for this, where the TS version used a type-guard function.
func (s Session) Valid() bool {
	return !s.ExpiresAt.IsZero() && time.Now().Before(s.ExpiresAt)
}
