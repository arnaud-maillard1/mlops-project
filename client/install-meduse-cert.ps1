# Install the meduse root certificate (Caddy internal CA) on Windows,
# then set the environment variables needed by Python and Node (Qwen Code).
# Run in PowerShell, as your normal user:  .\install-meduse-cert.ps1 [-Path .\meduse-root.crt]
param([string]$Path = ".\meduse-root.crt")
$ErrorActionPreference = "Stop"

if (-not (Test-Path $Path)) { throw "Certificate not found: $Path" }
$src = (Resolve-Path $Path).Path

# Show what is about to be trusted, to compare with the fingerprint published by the admins.
$cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2 $src
$hex = $cert.GetCertHashString([System.Security.Cryptography.HashAlgorithmName]::SHA256)
$fingerprint = (($hex -split '(..)' | Where-Object { $_ }) -join ':')
Write-Host "Certificate to trust: $($cert.Subject)"
Write-Host "SHA256 fingerprint:   $fingerprint"
$answer = Read-Host "Does the SHA256 fingerprint match the one given by the admins? [y/N]"
if ($answer -notmatch '^[Yy]$') { Write-Host "Aborted."; exit 1 }

# 1. Trust it for the current user (no admin rights needed; Windows asks for confirmation).
#    Chrome and Edge use this store.
Import-Certificate -FilePath $src -CertStoreLocation Cert:\CurrentUser\Root | Out-Null

# User copy, for tools that need an explicit path.
$dir = Join-Path $env:USERPROFILE ".meduse"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$crt = Join-Path $dir "meduse-root.crt"
Copy-Item $src $crt -Force

# 2. Node (Qwen Code): adds this certificate to Node's own list.
[Environment]::SetEnvironmentVariable("NODE_EXTRA_CA_CERTS", $crt, "User")

# 3. Python uses certifi, not the Windows store: build a combined bundle if Python is available.
$python = Get-Command python -ErrorAction SilentlyContinue
if ($python) {
  $certifi = & python -c "import certifi; print(certifi.where())" 2>$null
  if ($LASTEXITCODE -eq 0 -and $certifi) {
    $bundle = Join-Path $dir "ca-bundle.pem"
    Get-Content $certifi, $crt | Set-Content -Encoding ascii $bundle
    [Environment]::SetEnvironmentVariable("SSL_CERT_FILE", $bundle, "User")
    [Environment]::SetEnvironmentVariable("REQUESTS_CA_BUNDLE", $bundle, "User")
  } else {
    Write-Host "Python found but certifi is missing: run 'pip install certifi', then re-run this script."
  }
} else {
  Write-Host "Python not found: skipping the Python setup."
}

Write-Host ""
Write-Host "Done. Fully restart your browser and open a new terminal."
Write-Host "If Firefox still warns, import $crt in its certificate settings, under Authorities."
