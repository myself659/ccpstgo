# Recipes avoid POSIX-only shell syntax so they work whether GNU make picks
# sh.exe (Git Bash on PATH) or falls back to cmd.exe on Windows. That means:
# no `command -v`, no `/dev/null`, no `if [ ... ]`, and no quotes in echo —
# cmd.exe prints quotes literally and cannot open /dev/null.
# `clean` is the one place the two shells genuinely differ; see RM_DIR below.

.PHONY: run build test test-e2e lint fmt fmt-check vet vulncheck tidy clean cover docker-build

# Target platform. Defaults to the host; override to cross-compile:
#   make build GOOS=linux GOARCH=amd64
GOOS   ?= $(shell go env GOOS)
GOARCH ?= $(shell go env GOARCH)

ifeq ($(GOOS),windows)
  BINEXT := .exe
else
  BINEXT :=
endif

BIN := bin/server$(BINEXT)

# Which shell did make actually pick? Everything except `clean` is written
# to work either way; this only selects the delete commands, the "discard
# stderr" spelling, and the "succeed anyway" spelling.
ifeq (,$(findstring sh,$(notdir $(SHELL))))
  RM_DIR  := rmdir /s /q
  RM_FILE := del /q
  QUIET   := 2>NUL
  OK      := || exit 0
else
  RM_DIR  := rm -rf
  RM_FILE := rm -f
  QUIET   := 2>/dev/null
  OK      := || true
endif

run:
	go run ./cmd/server

# CGO off so the binary is static. That is what lets the distroless runtime
# image in the Dockerfile work (it ships no libc), and it keeps the build
# from silently depending on whichever gcc happens to be installed —
# relevant on Windows, where a stray MinGW on PATH would otherwise produce
# a dynamically linked binary.
#
# Set per-target, not globally, for two reasons:
#   1. `go test -race` requires cgo and fails outright under CGO_ENABLED=0
#      ("-race requires cgo"), so `test` must keep it on.
#   2. `export` puts the value straight into the recipe's environment.
#      The `VAR=value cmd` prefix form would depend on shell syntax, which
#      breaks when SHELL falls back to cmd.exe on Windows.
build: export CGO_ENABLED := 0
build: export GOOS   := $(GOOS)
build: export GOARCH := $(GOARCH)
build:
	go build -o $(BIN) ./cmd/server
	@echo wrote $(BIN) for $(GOOS)/$(GOARCH), CGO_ENABLED=0

test:
	go test -race -cover ./...

test-e2e:
	go test -tags=e2e ./test/e2e/...

cover:
	go test -race -coverprofile=coverage.out ./...
	go tool cover -html=coverage.out -o coverage.html
	@echo wrote coverage.html

# fmt WRITES, fmt-check READS. Both run the formatters declared in
# .golangci.yml (gofmt + goimports), so the set of formatters is defined in
# exactly one place instead of being duplicated here — and neither needs
# shell conditionals to detect whether goimports is installed.
# golangci-lint comes from mise.toml; run `mise install` if it is missing.
fmt:
	golangci-lint fmt

fmt-check:
	golangci-lint fmt --diff

vet:
	go vet ./...

# lint is read-only so it's safe in CI and never dirties the working tree.
lint: fmt-check vet
	golangci-lint run

vulncheck:
	govulncheck ./...

tidy:
	go mod tidy

# Silent and idempotent on either shell: nothing to delete is not an error.
clean:
	@$(RM_DIR) bin $(QUIET) $(OK)
	@$(RM_DIR) dist $(QUIET) $(OK)
	@$(RM_FILE) coverage.out $(QUIET) $(OK)
	@$(RM_FILE) coverage.html $(QUIET) $(OK)

docker-build:
	docker build -t my-project .
