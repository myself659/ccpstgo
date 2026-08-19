.PHONY: run build test test-e2e lint fmt fmt-check vet vulncheck tidy clean cover docker-build

run:
	go run ./cmd/server

build:
	CGO_ENABLED=0 go build -o bin/server ./cmd/server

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
