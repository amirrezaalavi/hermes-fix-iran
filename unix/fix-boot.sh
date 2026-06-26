#!/usr/bin/env bash
# fix-boot.sh — Fix slow Hermes Agent boot on macOS/Linux (Iran DNS issue)
#
# Usage: sudo ./fix-boot.sh
#
# What it does:
#   1. Removes HTTPS_PROXY and HTTP_PROXY from ~/.hermes/.env
#   2. Adds static /etc/hosts entries for models.dev

set -euo pipefail

HERMES_ENV="$HOME/.hermes/.env"
HOSTS_FILE="/etc/hosts"

MODELS_DEV_ENTRY="# Hermes Agent - models.dev (Cloudflare DOH resolved via socks5 proxy)
104.26.8.108    models.dev
104.26.9.108    models.dev"

echo "=== Fix Hermes Agent Slow Boot (Iran DNS) ==="
echo ""

# --- Step 1: Remove proxy from .env ---
if [ -f "$HERMES_ENV" ]; then
    if grep -q "HTTPS_PROXY=socks5h\|HTTP_PROXY=socks5h" "$HERMES_ENV" 2>/dev/null; then
        echo "[1/2] Removing proxy config from $HERMES_ENV ..."
        sed -i.bak \
            -e '/^HTTPS_PROXY=socks5h:\/\//d' \
            -e '/^HTTP_PROXY=socks5h:\/\//d' \
            -e '/^# Proxy for network requests/d' \
            "$HERMES_ENV"
        echo "      Done. Backup saved as ${HERMES_ENV}.bak"
    else
        echo "[1/2] No proxy config found in .env — skipping."
    fi
else
    echo "[1/2] $HERMES_ENV not found — skipping."
fi

# --- Step 2: Add hosts entries ---
if grep -q "models\.dev" "$HOSTS_FILE" 2>/dev/null; then
    echo "[2/2] models.dev already in $HOSTS_FILE — skipping."
else
    echo "[2/2] Adding models.dev to $HOSTS_FILE ..."
    echo "" >> "$HOSTS_FILE"
    echo "$MODELS_DEV_ENTRY" >> "$HOSTS_FILE"
    echo "      Done."
fi

echo ""
echo "=== Done. Restart Hermes to see the improvement. ==="
