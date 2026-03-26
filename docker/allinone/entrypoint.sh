#!/usr/bin/env bash
set -e

echo "=========================================="
echo "  DeerFlow All-in-One Container"
echo "=========================================="
echo ""

# Generate BETTER_AUTH_SECRET if not provided
if [ -z "$BETTER_AUTH_SECRET" ]; then
    SECRET_FILE="/app/backend/.deer-flow/.better-auth-secret"
    if [ -f "$SECRET_FILE" ]; then
        export BETTER_AUTH_SECRET
        BETTER_AUTH_SECRET="$(cat "$SECRET_FILE")"
        echo "[init] BETTER_AUTH_SECRET loaded from persisted file"
    else
        export BETTER_AUTH_SECRET
        BETTER_AUTH_SECRET="$(python3 -c 'import secrets; print(secrets.token_hex(32))')"
        echo "$BETTER_AUTH_SECRET" > "$SECRET_FILE"
        chmod 600 "$SECRET_FILE"
        echo "[init] BETTER_AUTH_SECRET generated"
    fi
fi

# Load .env file if it exists (export vars for child processes)
if [ -f /app/.env ]; then
    echo "[init] Loading environment from /app/.env"
    set -a
    # shellcheck disable=SC1091
    . /app/.env
    set +a
fi

# Ensure required directories exist
mkdir -p /app/backend/.deer-flow \
         /app/backend/.langgraph_api \
         /var/log/supervisor \
         /var/log/deerflow \
         /run/nginx

echo ""
echo "  Services:"
echo "    - nginx      (port 2026)"
echo "    - frontend   (port 3000)"
echo "    - gateway    (port 8001)"
echo "    - langgraph  (port 2024)"
echo ""
echo "  Access: http://localhost:2026"
echo "=========================================="
echo ""

exec /usr/bin/supervisord -c /etc/supervisor/conf.d/deerflow.conf
