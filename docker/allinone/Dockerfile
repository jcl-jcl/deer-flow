# DeerFlow All-in-One Docker Image
#
# Packages nginx + frontend + gateway + langgraph into a single image.
# Managed by supervisord; exposes port 2026.
#
# Build:
#   docker build -f docker/allinone/Dockerfile -t deer-flow:latest .
#
# Run:
#   docker run -d -p 2026:2026 \
#     -v $(pwd)/config.yaml:/app/backend/config.yaml:ro \
#     -v $(pwd)/.env:/app/.env:ro \
#     --name deer-flow deer-flow:latest
#
# Or with env vars directly:
#   docker run -d -p 2026:2026 \
#     -e TAVILY_API_KEY=xxx \
#     -v $(pwd)/config.yaml:/app/backend/config.yaml:ro \
#     --name deer-flow deer-flow:latest

ARG NODE_MAJOR=22
ARG PNPM_STORE_PATH=/root/.local/share/pnpm/store

# ── Stage 1: Build frontend ──────────────────────────────────────────────────
FROM node:22-alpine AS frontend-builder

ARG PNPM_STORE_PATH
RUN corepack enable && corepack install -g pnpm@10.26.2
RUN pnpm config set store-dir ${PNPM_STORE_PATH}

WORKDIR /build
COPY frontend ./frontend
RUN cd frontend && pnpm install --frozen-lockfile
RUN cd frontend && SKIP_ENV_VALIDATION=1 pnpm build

# ── Stage 2: Install backend dependencies ─────────────────────────────────────
# Use the same WORKDIR (/app) as the final stage so venv paths match after COPY.
FROM python:3.12-slim AS backend-builder

ARG NODE_MAJOR

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl build-essential gnupg ca-certificates \
    && mkdir -p /etc/apt/keyrings \
    && curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
       -o /etc/apt/keyrings/nodesource.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_${NODE_MAJOR}.x nodistro main" \
       > /etc/apt/sources.list.d/nodesource.list \
    && apt-get update && apt-get install -y nodejs \
    && rm -rf /var/lib/apt/lists/*

COPY --from=ghcr.io/astral-sh/uv:0.7.20 /uv /uvx /usr/local/bin/

WORKDIR /app
COPY backend ./backend
RUN --mount=type=cache,target=/root/.cache/uv \
    cd backend && uv sync

# ── Stage 3: Final all-in-one image ──────────────────────────────────────────
FROM python:3.12-slim

ARG NODE_MAJOR
ARG PNPM_STORE_PATH

# Install runtime dependencies: nginx, Node.js, supervisord
RUN apt-get update && apt-get install -y --no-install-recommends \
    nginx \
    curl \
    gnupg \
    ca-certificates \
    supervisor \
    && mkdir -p /etc/apt/keyrings \
    && curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
       -o /etc/apt/keyrings/nodesource.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_${NODE_MAJOR}.x nodistro main" \
       > /etc/apt/sources.list.d/nodesource.list \
    && apt-get update && apt-get install -y nodejs \
    && rm -rf /var/lib/apt/lists/*

# Install pnpm (needed by frontend runtime)
RUN corepack enable && corepack install -g pnpm@10.26.2
RUN pnpm config set store-dir ${PNPM_STORE_PATH}

# Install uv
COPY --from=ghcr.io/astral-sh/uv:0.7.20 /uv /uvx /usr/local/bin/

WORKDIR /app

# Copy backend (with venv from builder — paths match because builder uses /app too)
COPY --from=backend-builder /app/backend ./backend

# Copy built frontend
COPY --from=frontend-builder /build/frontend ./frontend

# Copy skills directory
COPY skills ./skills

# Copy default config files
COPY config.example.yaml ./backend/config.yaml
COPY extensions_config.example.json ./backend/extensions_config.json
COPY .env.example ./.env

# Copy allinone configs
COPY docker/allinone/nginx.conf /etc/nginx/nginx.conf
COPY docker/allinone/supervisord.conf /etc/supervisor/conf.d/deerflow.conf
COPY docker/allinone/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Create required directories
RUN mkdir -p /app/backend/.deer-flow \
    /app/backend/.langgraph_api \
    /var/log/supervisor \
    /var/log/deerflow \
    /run/nginx

ENV DEER_FLOW_HOME=/app/backend/.deer-flow
ENV DEER_FLOW_CONFIG_PATH=/app/backend/config.yaml
ENV DEER_FLOW_EXTENSIONS_CONFIG_PATH=/app/backend/extensions_config.json
ENV CI=true

EXPOSE 2026

HEALTHCHECK --interval=30s --timeout=10s --retries=3 \
    CMD curl -f http://localhost:2026/health || exit 1

ENTRYPOINT ["/entrypoint.sh"]
