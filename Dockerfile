# Build stage
FROM golang:1.25 AS build
WORKDIR /src
COPY go.mod go.sum* ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o /out/server ./cmd/server

# Runtime stage — static binary, no OS needed.
#
# The :nonroot tag is the whole point: the plain static-debian12 image runs
# as UID 0. Nothing here needs root — the binary listens on 8080, which is
# above the privileged-port cutoff — so drop it.
FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build --chown=nonroot:nonroot /out/server /server
USER nonroot:nonroot
EXPOSE 8080
ENTRYPOINT ["/server"]
