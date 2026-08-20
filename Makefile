# Recipes assume a POSIX shell. On Windows, run make from Git Bash (or any
# environment where sh.exe is on PATH) — GNU make picks it up automatically.
# From a bare cmd.exe there is no interpreter for the `if [ ... ]` in
# fmt-check or the `rm` in clean.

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
	@echo "wrote $(BIN) ($(GOOS)/$(GOARCH), CGO_ENABLED=0)"

test:
	go test -race -cover ./...

test-e2e:
	go test -tags=e2e ./test/e2e/...

cover:
	go test -race -coverprofile=coverage.out ./...
	go tool cover -html=coverage.out -o coverage.html
	@echo "wrote coverage.html"

# fmt WRITES. Use this locally; never in CI.
fmt:
	gofmt -w .
	@command -v goimports >/dev/null 2>&1 && goimports -w . \
		|| echo "goimports not installed (go install golang.org/x/tools/cmd/goimports@latest) — skipped"

# fmt-check READS. Fails if anything needs formatting.
fmt-check:
	@out="$$(gofmt -l .)"; \
	if [ -n "$$out" ]; then \
		echo "These files need gofmt (run 'make fmt'):"; echo "$$out"; exit 1; \
	fi

vet:
	go vet ./...

# lint is read-only so it's safe in CI and never dirties the working tree.
lint: fmt-check vet
	golangci-lint run

vulncheck:
	govulncheck ./...

tidy:
	go mod tidy

clean:
	rm -rf bin dist coverage.out coverage.html

docker-build:
	docker build -t my-project .
