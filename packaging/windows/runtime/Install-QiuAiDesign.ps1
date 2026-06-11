param(
  [Parameter(Mandatory = $true)]
  [ValidateSet('online', 'offline')]
  [string]$Mode,

  [Parameter(Mandatory = $true)]
  [string]$InstallDir,

  [string]$PayloadRoot = '',

  [string]$DataRoot = ''
)

$ErrorActionPreference = 'Stop'

function Write-Step {
  param([string]$Message)
  Write-Host "[QiuAi-design] $Message"
}

function Assert-Path {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Path,

    [Parameter(Mandatory = $true)]
    [string]$Label
  )

  if (-not (Test-Path -LiteralPath $Path)) {
    throw "$Label not found: $Path"
  }
}

function Invoke-Robocopy {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Source,

    [Parameter(Mandatory = $true)]
    [string]$Destination
  )

  New-Item -ItemType Directory -Force -Path $Destination | Out-Null
  & robocopy $Source $Destination /E /NFL /NDL /NJH /NJS /NP /R:1 /W:1 | Out-Null
  if ($LASTEXITCODE -ge 8) {
    throw "Robocopy failed: $Source -> $Destination"
  }
}

function Repair-VenvConfig {
  param(
    [Parameter(Mandatory = $true)]
    [string]$PythonDir,

    [Parameter(Mandatory = $true)]
    [string]$VenvDir
  )

  $configPath = Join-Path $VenvDir 'pyvenv.cfg'
  Assert-Path -Path $configPath -Label 'venv config'

  @(
    "home = $PythonDir"
    'include-system-site-packages = false'
    'version = 3.12.13'
    "executable = $(Join-Path $PythonDir 'python.exe')"
    "command = $(Join-Path $PythonDir 'python.exe') -m venv $VenvDir"
  ) | Set-Content -LiteralPath $configPath -Encoding ASCII
}

if ([string]::IsNullOrWhiteSpace($DataRoot)) {
  $DataRoot = Join-Path $env:LOCALAPPDATA 'QiuAi-design\data'
}

$InstallDir = [System.IO.Path]::GetFullPath($InstallDir)
$SupportDir = Join-Path $InstallDir 'support'
$PythonDir = Join-Path $InstallDir 'python'
$VenvDir = Join-Path $InstallDir 'venv'
$RuntimeDir = Join-Path $InstallDir 'runtime'
$PythonExe = Join-Path $PythonDir 'python.exe'
$VenvPythonExe = Join-Path $VenvDir 'Scripts\python.exe'
$RequirementsPath = Join-Path $RuntimeDir 'runtime-requirements.txt'
$WheelDir = Join-Path $RuntimeDir 'packages'

Assert-Path -Path $SupportDir -Label 'support directory'

New-Item -ItemType Directory -Force -Path $DataRoot | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $DataRoot 'logs') | Out-Null
New-Item -ItemType Directory -Force -Path $RuntimeDir | Out-Null

$ConfigPath = Join-Path $DataRoot 'invokeai.yaml'
if (-not (Test-Path -LiteralPath $ConfigPath)) {
  @"
schema_version: 4.0.3

host: 127.0.0.1
port: 9090
"@ | Set-Content -LiteralPath $ConfigPath -Encoding ASCII
}

if ($Mode -eq 'online') {
  $AppWheel = Get-ChildItem -LiteralPath $WheelDir -Filter 'invokeai-*.whl' | Select-Object -First 1

  Assert-Path -Path $PythonExe -Label 'embedded Python'
  Assert-Path -Path $RequirementsPath -Label 'runtime requirements'

  if ($null -eq $AppWheel) {
    throw "InvokeAI wheel not found: $WheelDir"
  }

  if (Test-Path -LiteralPath $VenvDir) {
    Write-Step "Removing existing virtual environment: $VenvDir"
    Remove-Item -LiteralPath $VenvDir -Recurse -Force
  }

  Write-Step "Creating virtual environment"
  & $PythonExe -m venv $VenvDir
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to create virtual environment"
  }

  Write-Step "Upgrading pip"
  & $VenvPythonExe -m pip install --upgrade pip
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to upgrade pip"
  }

  Write-Step 'Installing dependencies online'
  & $VenvPythonExe -m pip install `
    --prefer-binary `
    --extra-index-url 'https://download.pytorch.org/whl/cu128' `
    -r $RequirementsPath
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to install dependencies online"
  }
  Write-Step "Installing QiuAi-design application wheel: $($AppWheel.Name)"
  & $VenvPythonExe -m pip install --no-deps $AppWheel.FullName
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to install application wheel"
  }
} else {
  if ([string]::IsNullOrWhiteSpace($PayloadRoot)) {
    throw 'Offline installation requires PayloadRoot'
  }

  $PayloadRoot = [System.IO.Path]::GetFullPath($PayloadRoot)
  $PayloadPythonDir = Join-Path $PayloadRoot 'python'
  $PayloadVenvDir = Join-Path $PayloadRoot 'venv'

  Assert-Path -Path $PayloadPythonDir -Label 'offline python runtime'
  Assert-Path -Path $PayloadVenvDir -Label 'offline virtual environment'

  if (Test-Path -LiteralPath $PythonDir) {
    Write-Step "Removing existing Python runtime: $PythonDir"
    Remove-Item -LiteralPath $PythonDir -Recurse -Force
  }
  if (Test-Path -LiteralPath $VenvDir) {
    Write-Step "Removing existing virtual environment: $VenvDir"
    Remove-Item -LiteralPath $VenvDir -Recurse -Force
  }

  Write-Step 'Copying offline Python runtime'
  Invoke-Robocopy -Source $PayloadPythonDir -Destination $PythonDir

  Write-Step 'Copying offline virtual environment'
  Invoke-Robocopy -Source $PayloadVenvDir -Destination $VenvDir

  Write-Step 'Repairing offline virtual environment paths'
  Repair-VenvConfig -PythonDir $PythonDir -VenvDir $VenvDir
}

Write-Step 'Running pip check'
& $VenvPythonExe -m pip check
if ($LASTEXITCODE -ne 0) {
  throw "pip check failed"
}

Write-Step 'Writing install metadata'
$Metadata = [ordered]@{
  installed_at = (Get-Date).ToString('s')
  install_mode = $Mode
  install_dir = $InstallDir
  data_root = $DataRoot
}

if ($null -ne $AppWheel) {
  $Metadata.app_wheel = $AppWheel.Name
}

$Metadata | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $RuntimeDir 'install-metadata.json') -Encoding UTF8

Write-Step 'Install completed'
