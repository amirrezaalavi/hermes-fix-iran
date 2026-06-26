# Fix Hermes Agent Slow Boot in Iran

## The Problem

Hermes Agent fetches model metadata from `https://models.dev/api.json` on every
boot. This endpoint is a Cloudflare-hosted registry that provides context lengths,
vision capabilities, and provider info for 144+ LLM providers.

**In Iran**, DNS resolution for Cloudflare-hosted domains frequently hangs or
times out because:

1. **Sanctions-related DNS filtering** — Iranian ISPs block or slow DNS lookups
   for many Western cloud providers, including Cloudflare.
2. **No direct DNS path** — standard DNS queries (UDP/53) to Cloudflare
   (`1.1.1.1`, `1.0.0.1`) are often intercepted or dropped by the national
   firewall (the "Digital Curtain").
3. **HTTPS proxy workaround** — users route traffic through a local SOCKS5 proxy
   (typically `127.0.0.1:10808`) to bypass the filter, but Hermes doesn't
   use the system proxy for DNS — it relies on the OS resolver, which fails.

The result: Hermes hangs for 15–30 seconds on every startup while the
`models.dev` DNS lookup times out. The disk cache (`~/.hermes/models_dev_cache.json`)
is updated hourly and already has all the data, but the startup code still
tries the network first.

## The Fix

Two changes eliminate the delay:

1. **Remove the proxy env vars from `.env`** — `HTTPS_PROXY` and `HTTP_PROXY` in
   `~/.hermes/.env` are unnecessary if `/etc/hosts` resolves `models.dev` directly.
2. **Add a static `/etc/hosts` entry for `models.dev`** — bypasses DNS entirely,
   making the lookup instant. The IPs below are resolved via Cloudflare DNS-over-HTTPS
   (DOH) through the SOCKS5 proxy and are valid as of June 2026. Cloudflare IPs
   change rarely; re-resolve with the included script if needed.

## IPs

Resolved via Cloudflare DOH (`cloudflare-dns.com/dns-query?name=models.dev&type=A`)
through `socks5h://127.0.0.1:10808`:

```
104.26.8.108    models.dev
104.26.9.108    models.dev
```

## How to Apply

### Unix (macOS / Linux)

```bash
# Make the script executable and run it
chmod +x unix/fix-boot.sh
sudo ./unix/fix-boot.sh
```

The script will:
- Remove `HTTPS_PROXY` and `HTTP_PROXY` from `~/.hermes/.env`
- Append the static hosts entries to `/etc/hosts`

### Windows

Run PowerShell as Administrator:

```powershell
.\windows\fix-boot.ps1
```

The script will:
- Remove `HTTPS_PROXY` and `HTTP_PROXY` from `%USERPROFILE%\.hermes\.env`
- Append the static hosts entries to `C:\Windows\System32\drivers\etc\hosts`

### Manual (any OS)

1. Open `~/.hermes/.env` in a text editor
2. Delete or comment out these lines:
   ```
   HTTPS_PROXY=socks5h://127.0.0.1:10808
   HTTP_PROXY=socks5h://127.0.0.1:10808
   ```
3. Add to your hosts file:
   - macOS/Linux: `/etc/hosts`
   - Windows: `C:\Windows\System32\drivers\etc\hosts`
   ```
   # Hermes Agent - models.dev
   104.26.8.108    models.dev
   104.26.9.108    models.dev
   ```

## Re-resolving IPs

Cloudflare IPs change infrequently, but if the site goes down, re-resolve:

```bash
# Requires a working proxy
curl -s --proxy socks5h://127.0.0.1:10808 \
  'https://cloudflare-dns.com/dns-query?name=models.dev&type=A' \
  -H 'accept: application/dns-json' | python3 -m json.tool
```

Or use `unix/resolve.sh` (requires `curl` and `python3`).

## How It Works

```
Before (slow):
  Hermes boot → DNS lookup models.dev → ISP blocks → timeout (15-30s) → fallback to cache

After (instant):
  Hermes boot → /etc/hosts resolves models.dev → connect immediately → refresh cache
```

## Notes

- This only affects the **first boot** speed. Once the disk cache is warm,
  Hermes uses it regardless of network status.
- The `models_dev_cache.json` file is 2.4MB and covers 144 providers.
  It refreshes hourly when Hermes is running.
- If you need Hermes to reach other Cloudflare-hosted sites, you may need
  additional hosts entries. Use the re-resolve script to look them up.
