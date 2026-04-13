# ── Build stage ──────────────────────────────────────────────────────────────
FROM golang:1.22-bookworm AS builder

WORKDIR /src

# Cache dependency downloads separately from source changes.
COPY go.mod go.sum ./
RUN go mod download

# Copy source and build. CGO is required by go-sqlite3.
COPY . .
RUN CGO_ENABLED=1 GOOS=linux go build -trimpath -ldflags="-s -w" -o /todo-server .

# ── Runtime stage ─────────────────────────────────────────────────────────────
# debian:bookworm-slim ships the glibc that the CGo binary links against.
FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY --from=builder /todo-server .

# Data directory for the SQLite database (mount a volume here).
RUN mkdir -p /data
ENV DATA_DIR=/data
ENV ADDR=:8080

EXPOSE 8080

USER nobody
ENTRYPOINT ["/app/todo-server"]
