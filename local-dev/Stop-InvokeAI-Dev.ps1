$ErrorActionPreference = 'Stop'

$repoRoot = 'D:\Workspace\InvokeAI'
$devRoot = Join-Path $repoRoot '.local\invokeai-dev-root'

$processes = Get-CimInstance Win32_Process |
  Where-Object {
    $_.Name -eq 'python.exe' -and
    $_.CommandLine -like '*scripts\invokeai-web.py*' -and
    $_.CommandLine -like ('*' + $devRoot + '*')
  }

if (-not $processes) {
  Write-Output 'No InvokeAI dev service is running.'
  exit 0
}

$processes | ForEach-Object {
  Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}

Write-Output 'InvokeAI dev service stopped.'
