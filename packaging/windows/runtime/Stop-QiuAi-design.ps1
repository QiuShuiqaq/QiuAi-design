$ErrorActionPreference = 'Stop'

$installDir = Split-Path -Parent $PSScriptRoot
$dataRoot = Join-Path $env:LOCALAPPDATA 'QiuAi-design\data'
$venvPython = Join-Path $installDir 'venv\Scripts\python.exe'

$processes = Get-CimInstance Win32_Process |
  Where-Object {
    (
      ($_.Name -eq 'invokeai-web.exe' -and $_.CommandLine -like ('*' + $dataRoot + '*')) -or
      (
        $_.Name -eq 'python.exe' -and
        $_.ExecutablePath -eq $venvPython -and
        $_.CommandLine -like ('*' + $dataRoot + '*')
      )
    )
  }

if (-not $processes) {
  Write-Host 'QiuAi-design is not running.'
  exit 0
}

$processes | ForEach-Object {
  Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
  Write-Host "Stopped PID: $($_.ProcessId)"
}
