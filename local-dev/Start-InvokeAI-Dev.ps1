$ErrorActionPreference = 'Stop'

$repoRoot = 'D:\Workspace\InvokeAI'
$devRoot = Join-Path $repoRoot '.local\invokeai-dev-root'
$stdoutLog = Join-Path $repoRoot '.local\invokeai-dev-stdout.log'
$stderrLog = Join-Path $repoRoot '.local\invokeai-dev-stderr.log'
$pythonExe = Join-Path $repoRoot '.venv\Scripts\python.exe'

New-Item -ItemType Directory -Force -Path $devRoot | Out-Null

Get-CimInstance Win32_Process |
  Where-Object {
    $_.Name -eq 'python.exe' -and
    $_.CommandLine -like '*scripts\invokeai-web.py*' -and
    $_.CommandLine -like ('*' + $devRoot + '*')
  } |
  ForEach-Object {
    Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
  }

if (Test-Path $stdoutLog) {
  Clear-Content -Path $stdoutLog
}

if (Test-Path $stderrLog) {
  Clear-Content -Path $stderrLog
}

Start-Process `
  -FilePath $pythonExe `
  -ArgumentList @('scripts\invokeai-web.py', '--root', $devRoot) `
  -WorkingDirectory $repoRoot `
  -RedirectStandardOutput $stdoutLog `
  -RedirectStandardError $stderrLog `
  -WindowStyle Hidden

Write-Output "InvokeAI dev service started."
Write-Output "Root: $devRoot"
Write-Output 'URL: http://127.0.0.1:9090'
Write-Output "Logs: $stderrLog"
