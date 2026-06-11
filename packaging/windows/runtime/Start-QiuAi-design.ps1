$ErrorActionPreference = 'Stop'

function Get-AppPaths {
  $installDir = Split-Path -Parent $PSScriptRoot
  $supportDir = $PSScriptRoot
  $dataRoot = Join-Path $env:LOCALAPPDATA 'QiuAi-design\data'
  $venvPython = Join-Path $installDir 'venv\Scripts\python.exe'
  $launcherPy = Join-Path $supportDir 'Launch-QiuAiDesign.py'
  $stdoutLog = Join-Path $dataRoot 'logs\qiuai-stdout.log'
  $stderrLog = Join-Path $dataRoot 'logs\qiuai-stderr.log'

  [PSCustomObject]@{
    InstallDir = $installDir
    SupportDir = $supportDir
    DataRoot = $dataRoot
    VenvPython = $venvPython
    LauncherPy = $launcherPy
    StdoutLog = $stdoutLog
    StderrLog = $stderrLog
    Url = 'http://127.0.0.1:9090'
  }
}

function Ensure-Root {
  param([pscustomobject]$Paths)

  New-Item -ItemType Directory -Force -Path $Paths.DataRoot | Out-Null
  New-Item -ItemType Directory -Force -Path (Join-Path $Paths.DataRoot 'logs') | Out-Null

  $configPath = Join-Path $Paths.DataRoot 'invokeai.yaml'
  if (-not (Test-Path -LiteralPath $configPath)) {
    @"
schema_version: 4.0.3

host: 127.0.0.1
port: 9090
"@ | Set-Content -LiteralPath $configPath -Encoding ASCII
  }
}

function Get-RunningProcess {
  param([pscustomobject]$Paths)

  Get-CimInstance Win32_Process |
    Where-Object {
      (
        ($_.Name -eq 'invokeai-web.exe' -and $_.CommandLine -like ('*' + $Paths.DataRoot + '*')) -or
        (
          $_.Name -eq 'python.exe' -and
          $_.ExecutablePath -eq $Paths.VenvPython -and
          $_.CommandLine -like ('*' + $Paths.DataRoot + '*')
        )
      )
    } |
    Select-Object -First 1
}

function Wait-ForReady {
  param(
    [pscustomobject]$Paths,
    [int]$TimeoutSeconds = 180
  )

  $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
  while ((Get-Date) -lt $deadline) {
    $running = Get-RunningProcess -Paths $Paths
    if (-not $running) {
      break
    }

    try {
      Invoke-WebRequest -Uri $Paths.Url -UseBasicParsing -TimeoutSec 2 | Out-Null
      return $true
    } catch {
      Start-Sleep -Seconds 2
    }
  }

  return $false
}

$paths = Get-AppPaths
Ensure-Root -Paths $paths

if (-not (Test-Path -LiteralPath $paths.VenvPython)) {
  throw "Launcher not found: $($paths.VenvPython)"
}
if (-not (Test-Path -LiteralPath $paths.LauncherPy)) {
  throw "Launcher script not found: $($paths.LauncherPy)"
}

$running = Get-RunningProcess -Paths $paths
if ($running) {
  Write-Host "QiuAi-design is already running. PID: $($running.ProcessId)"
  Start-Process $paths.Url
  exit 0
}

if (Test-Path -LiteralPath $paths.StdoutLog) {
  Clear-Content -LiteralPath $paths.StdoutLog
}
if (Test-Path -LiteralPath $paths.StderrLog) {
  Clear-Content -LiteralPath $paths.StderrLog
}

Start-Process `
  -FilePath $paths.VenvPython `
  -ArgumentList @(
    $paths.LauncherPy,
    '--root',
    $paths.DataRoot
  ) `
  -WorkingDirectory $paths.InstallDir `
  -RedirectStandardOutput $paths.StdoutLog `
  -RedirectStandardError $paths.StderrLog `
  -WindowStyle Hidden | Out-Null

if (-not (Wait-ForReady -Paths $paths)) {
  throw "QiuAi-design failed to start. Check log: $($paths.StderrLog)"
}

Start-Process $paths.Url
Write-Host "QiuAi-design started. URL: $($paths.Url)"
