# ==========================================
# Stage 1: Build binary (Multi-stage build)
# ==========================================
ARG GO_VERSION=1.26
FROM golang:${GO_VERSION}-alpine AS builder

WORKDIR /build

# Install build dependencies
RUN apk add --no-cache git ca-certificates tzdata

# Cache Go modules
COPY go.mod go.sum ./
RUN go mod download

# Copy application source code
COPY . .

# Versioning arguments matching project build system
ARG VERSION=3.6.1
ARG GIT_COMMIT=release
ARG BUILD_TIME

# Build static binary (CGO disabled, stripped debug symbols)
RUN CGO_ENABLED=0 GOOS=linux go build \
    -ldflags "-s -w \
      -X 'github.com/haierkeys/fast-note-sync-service/internal/app.Version=${VERSION}' \
      -X 'github.com/haierkeys/fast-note-sync-service/internal/app.GitTag=${GIT_COMMIT}' \
      -X 'github.com/haierkeys/fast-note-sync-service/internal/app.BuildTime=${BUILD_TIME}'" \
    -o /build/fast-note-sync-service .

# ==========================================
# Stage 2: Minimal runtime image
# ==========================================
FROM alpine:3.21

ENV TZ=Asia/Jakarta \
    P_NAME=fast-note-sync \
    P_BIN=fast-note-sync-service

# ca-certificates: TLS verification for outbound HTTPS (S3, WebDAV, Cloudflare)
# tzdata: Timezone support
# curl: Healthcheck probing
# bash: Shell execution support
RUN apk add --no-cache ca-certificates tzdata curl bash

WORKDIR /${P_NAME}

# Copy compiled executable from builder stage
COPY --from=builder /build/fast-note-sync-service /${P_NAME}/${P_BIN}

# Copy entrypoint script
COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh /${P_NAME}/${P_BIN}

# Pre-create standard persistent directories
RUN mkdir -p /${P_NAME}/config /${P_NAME}/storage/logs /${P_NAME}/storage/database /${P_NAME}/storage/temp /${P_NAME}/storage/uploads

# HTTP API and WebGUI port
EXPOSE 9000

# Persistent volumes for Coolify storage mounts
VOLUME ["/${P_NAME}/config", "/${P_NAME}/storage"]

# Healthcheck monitoring
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD curl -f http://127.0.0.1:9000/api/health || exit 1

ENTRYPOINT ["/entrypoint.sh"]
CMD ["run"]
