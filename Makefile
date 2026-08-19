.PHONY: run build test test-e2e lint fmt vet vulncheck docker-build

run:
	go run ./cmd/server

build:
	CGO_ENABLED=0 go build -o bin/server ./cmd/server

test:
	go test -race -cover ./...

test-e2e:
	go test -tags=e2e ./test/e2e/...

fmt:
	gofmt -l -w .
	goimports -l -w .

vet:
	go vet ./...

lint: fmt vet
	golangci-lint run

vulncheck:
	govulncheck ./...

docker-build:
	docker build -t my-project .
