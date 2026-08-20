# Recipes run under cmd.exe on Windows and sh everywhere else (see SHELL
# below), and are written to work under either: no `command -v`, no
# /dev/null, no `if [ ... ]`, no `\` line continuations (cmd has none), and
# no quotes in echo — cmd prints those literally. Where the two genuinely
# differ, the difference is a variable (RM_DIR, QUIET, OK, EXE), not an
# `ifeq` around a whole recipe.

.PHONY: run build build-debug release version test test-e2e lint fmt fmt-check vet vulncheck tidy clean cover docker-build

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

# Which shell runs the recipes is DECIDED here, not detected. On Windows,
# GNU make ignores a SHELL inherited from the environment and falls back to
# cmd.exe on its own, so $(SHELL) can say /usr/bin/bash while every recipe
# actually runs under cmd — which is how `make clean` ended up running
# `rm -rf bin 2>/dev/null` in a shell that has neither `rm` nor /dev/null.
# Assigning SHELL in the makefile is honoured on every platform, so this is
# the one spelling that makes $(SHELL) and reality agree.
#
# $(OS) comes from Windows itself, not from a shell, so the test is safe to
# make before any shell has been chosen.
#
# To force POSIX recipes anyway (Git Bash, WSL): make clean SHELL=/bin/sh
ifeq ($(OS),Windows_NT)
  SHELL       := cmd.exe
  .SHELLFLAGS := /c
endif

# The delete commands, the "discard stderr" spelling and the "succeed
# anyway" spelling are the only places the two shells genuinely differ.
# Every other recipe is written to work under either.
ifeq (,$(findstring sh,$(notdir $(SHELL))))
  RM_DIR  := rmdir /s /q
  RM_FILE := del /q
  QUIET   := 2>NUL
  OK      := || exit 0
  # cmd.exe cannot execute a path spelled with forward slashes.
  EXE     := $(subst /,\,$(BIN))
  # cmd eats a lone % on the command line, so git's --format=%cI arrives as
  # --format=cI ("fatal: invalid --pretty format"). Doubling it survives.
  PCT     := %%
else
  RM_DIR  := rm -rf
  RM_FILE := rm -f
  QUIET   := 2>/dev/null
  OK      := || true
  EXE     := $(BIN)
  PCT     := %
endif

# ---------------------------------------------------------------------------
# One codebase, many binaries: what varies is stamped in at link time (-X) or
# selected at compile time (build tags). Neither is configuration — a build
# stamp you could override with an env var is useless for tracing an incident
# back to a commit, and a debug endpoint gated by an `if` is still shipped to
# production.
# ---------------------------------------------------------------------------

# Ask git only when there is a repo to ask about. The obvious alternative —
# running git anyway and discarding stderr with `2>NUL` / `2>/dev/null` —
# cannot be spelled portably here: $(shell) does not necessarily use $(SHELL)
# on Windows, so a makefile that detected sh.exe could still have its $(shell)
# calls executed by cmd.exe, which then fails to open /dev/null and prints
# "系统找不到指定的路径" three times. $(wildcard) is pure make, no shell at all.
#
# .git is a directory in a normal clone and a file in a worktree or submodule;
# $(wildcard) matches both.
GIT_PRESENT := $(wildcard .git)

# Overridable so a release pipeline can pass the tag it is building:
#   make build VERSION=v1.2.3
ifneq (,$(GIT_PRESENT))
  VERSION ?= $(shell git describe --tags --always --dirty)
  COMMIT  ?= $(shell git rev-parse --short=12 HEAD)
  DATE    ?= $(shell git log -1 --format=$(PCT)cI)
endif

# Defaults for a non-git checkout (an unpacked tarball), where the block
# above never ran. buildinfo then falls back to the vcs stamp Go itself
# embeds, so `none` rarely survives to the -version output.
# `override` is what makes this also catch an explicitly empty
# `make build VERSION=`: a command-line variable beats every plain makefile
# assignment, so without it the guard is skipped and the binary ends up
# reporting `version=`. It does not clobber a real command-line value —
# $(VERSION) still expands to it and the $(if) keeps it.
override VERSION := $(if $(VERSION),$(VERSION),dev)
override COMMIT  := $(if $(COMMIT),$(COMMIT),none)
override DATE    := $(if $(DATE),$(DATE),unknown)

MODULE := $(shell go list -m)
STAMP  := $(MODULE)/internal/buildinfo

# -s -w drop the symbol table and DWARF: ~25% off the binary, and nothing is
# lost that a stack trace needs (function names live elsewhere). Keep them out
# of build-debug, where a debugger does need them.
LDFLAGS := -s -w   -X $(STAMP).Version=$(VERSION)   -X $(STAMP).Commit=$(COMMIT)   -X $(STAMP).Date=$(DATE)

# Optional features compiled in by tag. Empty by default; each entry must
# correspond to a //go:build-guarded file that registers itself with
# buildinfo.AddFeature, so `server -version` reports what actually linked.
#   make build TAGS=pprof
TAGS ?=
TAGFLAG = $(if $(TAGS),-tags $(TAGS),)

# -trimpath removes local filesystem paths from the binary, which is both a
# small information leak and the main reason two machines produce different
# bytes from the same commit.
GOFLAGS_BUILD = -trimpath $(TAGFLAG)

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
	go build $(GOFLAGS_BUILD) -ldflags "$(LDFLAGS)" -o $(BIN) ./cmd/server
	@echo wrote $(BIN) -- $(GOOS)/$(GOARCH) $(VERSION) $(COMMIT) tags=$(TAGS)

# Same code, different binary: debug symbols kept for delve, pprof endpoints
# linked in. Never ship this one.
build-debug: TAGS := pprof
build-debug: LDFLAGS := -X $(STAMP).Version=$(VERSION)-debug -X $(STAMP).Commit=$(COMMIT) -X $(STAMP).Date=$(DATE)
build-debug: build

# What the binary itself reports, which is the only version string that
# matters — it comes from the linked-in values, not from re-running git.
version: build
	@$(EXE) -version

# Cross-compiled release matrix. Recursing into `build` per platform (rather
# than a shell loop) keeps this working under cmd.exe, and each sub-make gets
# the GOOS/GOARCH split out of the target name by make itself.
PLATFORMS := linux-amd64 linux-arm64 darwin-arm64 darwin-amd64 windows-amd64

release: $(addprefix dist/,$(PLATFORMS))

# FORCE, because dist/<platform> is a real directory: without it make sees the
# directory already exists and declares the target up to date, so a second
# `make release` would silently ship stale binaries.
dist/%: FORCE
	@$(MAKE) build GOOS=$(word 1,$(subst -, ,$*)) GOARCH=$(word 2,$(subst -, ,$*)) 		BIN=$@/server$(if $(findstring windows,$*),.exe,) 		VERSION=$(VERSION) COMMIT=$(COMMIT) DATE=$(DATE) TAGS=$(TAGS)

test:
	go test -race -cover $(TAGFLAG) ./...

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
	go vet $(TAGFLAG) ./...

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

FORCE:
.PHONY: FORCE

docker-build:
	docker build -t my-project:$(VERSION) 		--build-arg VERSION=$(VERSION) --build-arg COMMIT=$(COMMIT) --build-arg DATE=$(DATE) 		--build-arg TAGS=$(TAGS) .
