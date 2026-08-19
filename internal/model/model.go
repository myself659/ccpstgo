// Package model holds domain types shared across packages. Keep this to
// genuinely shared shapes — a type used by only one package belongs there
// instead.
package model

import "time"

// Response is a generic envelope, mirroring the TS template's ApiResponse<T>.
type Response[T any] struct {
	Data  T      `json:"data"`
	Error string `json:"error,omitempty"`
}

// Widget is a placeholder domain type — replace with your real ones.
type Widget struct {
	ID        string    `json:"id"`
	Name      string    `json:"name"`
	CreatedAt time.Time `json:"created_at"`
}
