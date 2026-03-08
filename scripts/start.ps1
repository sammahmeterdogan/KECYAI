param(
  [ValidateSet("base", "autostart", "hardware", "hardware-autostart")]
  [string]$Profile = "base",
  [switch]$SkipPreflight,
  [switch]$NoBrowser
)

$ErrorActionPreference = "Stop"

# Resolve repo root from this script location
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot  = Resolve-Path (Join-Path $scriptDir "..")

Set-Location $repoRoot

$logsDir = Join-Path $scriptDir "_logs"
New-Item -ItemType Directory -Force -Path $logsDir | Out-Null

$ts = Get-Date -Format "yyyyMMdd_HHmmss"
$logFile = Join-Path $logsDir ("start_{0}.log" -f $ts)

function Log([string]$msg) {
  $line = "[{0}] {1}" -f (Get-Date -Format "HH:mm:ss"), $msg
  $line | Tee-Object -FilePath $logFile -Append
}

function Get-ComposeFiles([string]$startProfile) {
  $files = @("infra/compose/docker-compose.yml")
  if ($startProfile -eq "autostart" -or $startProfile -eq "hardware-autostart") {
    $files += "infra/compose/docker-compose.autostart.yml"
  }
  if ($startProfile -eq "hardware" -or $startProfile -eq "hardware-autostart") {
    $files += "infra/compose/docker-compose.hardware.yml"
  }
  return $files
}

try {
  Log "Repo root: $repoRoot"
  Log "Starting docker compose stack (project=kecyai)..."
  Log "Startup profile: $Profile"

  # Avoid bake/buildx edge-cases where images are not loaded/tagged locally.
  $env:COMPOSE_BAKE = "0"

  if (-not $SkipPreflight) {
    $preflightScript = Join-Path $scriptDir "preflight.ps1"
    if (Test-Path $preflightScript) {
      $requireWsl = $Profile.StartsWith("hardware")
      Log "Running preflight checks..."
      & $preflightScript -RequireWsl:$requireWsl
      if ($LASTEXITCODE -ne 0) {
        throw "Preflight failed. See preflight log under scripts/_logs."
      }
    } else {
      Log "WARN: preflight script not found. Continuing without preflight."
    }
  } else {
    Log "Skipping preflight checks (--SkipPreflight)."
  }

  $composeFiles = Get-ComposeFiles $Profile
  foreach ($file in $composeFiles) {
    Log "Compose file: $file"
  }

  $composeArgs = @("compose", "-p", "kecyai")
  foreach ($file in $composeFiles) {
    $composeArgs += @("-f", $file)
  }
  $composeArgs += @("up", "-d", "--build")

  & docker @composeArgs 2>&1 | Tee-Object -FilePath $logFile -Append
  if ($LASTEXITCODE -ne 0) {
    throw "docker compose up failed (exit code: $LASTEXITCODE)"
  }

  Start-Sleep -Seconds 2

  if (-not $NoBrowser) {
    $url = "http://localhost:3000/kecy/platform/teleop"
    Log "Opening UI: $url"
    Start-Process $url
  } else {
    Log "No browser launch requested (--NoBrowser)."
  }

  Log "Done."
  exit 0
}
catch {
  Log "ERROR: $($_.Exception.Message)"
  Log "Tip: Open this log: $logFile"
  exit 1
}
