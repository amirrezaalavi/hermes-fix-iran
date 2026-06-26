#!/usr/bin/env bash
# resolve.sh — Re-resolve models.dev IPs via Cloudflare DOH through SOCKS5 proxy
#
# Usage: ./resolve.sh [socks5_proxy]
# Default proxy: socks5h://127.0.0.1:10808
#
# Requires: curl, python3

set -euo pipefail

PROXY="${1:-socks5h://127.0.0.1:10808}"
DOMAIN="models.dev"

echo "Resolving $DOMAIN via Cloudflare DOH through $PROXY ..."
echo ""

RESULT=$(curl -s --proxy "$PROXY" \
    "https://cloudflare-dns.com/dns-query?name=${DOMAIN}&type=A" \
    -H 'accept: application/dns-json')

echo "$RESULT" | python3 -c "
import sys, json
data = json.load(sys.stdin)
if data.get('Status') != 0:
    print(f'Error: DNS query failed (Status: {data.get(\"Status\")})')
    sys.exit(1)
answers = data.get('Answer', [])
if not answers:
    print('Error: No A records found')
    sys.exit(1)
print('# /etc/hosts entries for $DOMAIN')
for a in answers:
    if a.get('type') == 1:
        print(f\"{a['data']:<16} {a['name']}\")
"

echo ""
echo "Copy the lines above to /etc/hosts (or run fix-boot.sh)."
