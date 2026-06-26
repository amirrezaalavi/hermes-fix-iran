<# 
.SYNOPSIS
    Fix slow Hermes Agent boot on Windows (Iran DNS issue).

.DESCRIPTION
    1. Removes HTTPS_PROXY and HTTP_PROXY from %USERPROFILE%\.hermes\.env
    2. Adds static hosts entries for models.dev

    Must be run as Administrator (hosts file requires elevated privileges).

.EXAMPLE
    # Right-click PowerShell → Run as Administrator
    .\fix-boot.ps1
#>

$ErrorActionPreference = "Stop"

$hermesEnv = Join-Path $env:USERPROFILE ".hermes\.env"
$hostsFile = "$env:SystemRoot\System32\drivers\etc\hosts"

$modelsDevEntry = @"

# Hermes Agent - models.dev (Cloudflare DOH resolved via socks5 proxy)
104.26.8.108    models.dev
104.26.9.108    models.dev
"@

Write-Host "=== Fix Hermes Agent Slow Boot (Iran DNS) ===" -ForegroundColor Cyan
Write-Host ""

# --- Step 1: Remove proxy from .env ---
if (Test-Path $hermesEnv) {
    $content = Get-Content $hermesEnv -Raw
    $proxyPattern = '(?m)^HTTPS_PROXY=socks5h://.*$|^HTTP_PROXY=socks5h://.*$|^# Proxy for network requests.*$'
    
    if ($content -match 'socks5h') {
        Write-Host "[1/2] Removing proxy config from $hermesEnv ..."
        $newContent = $content -replace $proxyPattern, ''
        # Remove empty lines left behind (consecutive newlines)
        $newContent = $newContent -replace "(`r?`n){3,}", "`r`n`r`n"
        Set-Content -Path $hermesEnv -Value $newContent -NoNewline
        Write-Host "      Done." -ForegroundColor Green
    } else {
        Write-Host "[1/2] No proxy config found in .env — skipping." -ForegroundColor Yellow
    }
} else {
    Write-Host "[1/2] $hermesEnv not found — skipping." -ForegroundColor Yellow
}

# --- Step 2: Add hosts entries ---
$existingHosts = Get-Content $hostsFile -Raw
if ($existingHosts -match 'models\.dev') {
    Write-Host "[2/2] models.dev already in hosts file — skipping." -ForegroundColor Yellow
} else {
    Write-Host "[2/2] Adding models.dev to $hostsFile ..."
    Add-Content -Path $hostsFile -Value $modelsDevEntry
    Write-Host "      Done." -ForegroundColor Green
}

Write-Host ""
Write-Host "=== Done. Restart Hermes to see the improvement. ===" -ForegroundColor Cyan
