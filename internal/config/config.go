// Package config loads configuration from environment variables. Keep it
// this explicit — reach for a library like viper only once plain
// os.Getenv calls actually get unwieldy.
package config

import (
	"fmt"
	"os"
)

type Config struct {
	Port        string
	LogLevel    string
	DatabaseURL string
}

func Load() (Config, error) {
	cfg := Config{
		Port:        getEnv("PORT", "8080"),
		LogLevel:    getEnv("LOG_LEVEL", "info"),
		DatabaseURL: os.Getenv("DATABASE_URL"),
	}

	if cfg.DatabaseURL == "" {
		return cfg, fmt.Errorf("DATABASE_URL is required")
	}

	return cfg, nil
}

func getEnv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}
