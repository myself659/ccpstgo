// Package config loads configuration from environment variables. Keep it
// this explicit — reach for a library like viper only once plain
// os.Getenv calls actually get unwieldy.
package config

import (
	"fmt"
	"os"
	"strconv"
)

type Config struct {
	Port        string
	LogLevel    string
	DatabaseURL string
}

func Load() (Config, error) {
	cfg := Config{
		// DatabaseURL is optional: empty means "run against the in-memory
		// store" (see cmd/server/main.go). Make it required here once a
		// real database is wired up and the app can't work without one.
		Port:        getEnv("PORT", "8080"),
		LogLevel:    getEnv("LOG_LEVEL", "info"),
		DatabaseURL: os.Getenv("DATABASE_URL"),
	}

	if _, err := strconv.Atoi(cfg.Port); err != nil {
		return cfg, fmt.Errorf("PORT must be a number, got %q", cfg.Port)
	}

	return cfg, nil
}

func getEnv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}
