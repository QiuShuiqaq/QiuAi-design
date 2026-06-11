$ErrorActionPreference = 'Stop'

$repoRoot = 'D:\Workspace\InvokeAI'
$packageRoot = 'D:\Workspace\package'
$buildRoot = Join-Path $repoRoot 'build\windows-packaging'
$offlineStage = Join-Path $buildRoot 'offline-stage'
$offlineBundle = Join-Path $buildRoot 'offline-bundle'
$offlineRuntime = Join-Path $buildRoot 'offline-runtime-src'
$runtimeSource = Join-Path $repoRoot 'packaging\windows\runtime'
$offlineInstallerScript = Join-Path $repoRoot 'packaging\windows\qiuai-offline-installer.nsi'
$makensis = 'C:\Program Files (x86)\NSIS\makensis.exe'
$portablePython = 'C:\Users\admin\AppData\Roaming\uv\python\cpython-3.12-windows-x86_64-none'
$patchmatchSeedDir = Join-Path $repoRoot '.venv\Lib\site-packages\patchmatch'
$docsDir = Join-Path $repoRoot 'packaging\windows\docs'
$uv = 'C:\Users\admin\.local\bin\uv.exe'

function Write-Step {
  param([string]$Message)
  Write-Host "[build] $Message"
}

function Reset-Dir {
  param([string]$Path)

  if (Test-Path -LiteralPath $Path) {
    Remove-Item -LiteralPath $Path -Recurse -Force
  }

  New-Item -ItemType Directory -Force -Path $Path | Out-Null
}

function Copy-StageCommon {
  param(
    [string]$StageDir,
    [string]$WheelPath,
    [string]$RequirementsPath,
    [bool]$IncludePython,
    [bool]$IncludeRuntime
  )

  $supportDir = Join-Path $StageDir 'support'

  New-Item -ItemType Directory -Force -Path $supportDir | Out-Null

  Copy-Item -LiteralPath (Join-Path $runtimeSource 'Install-QiuAiDesign.ps1') -Destination $supportDir
  Copy-Item -LiteralPath (Join-Path $runtimeSource 'Launch-QiuAiDesign.py') -Destination $supportDir
  Copy-Item -LiteralPath (Join-Path $runtimeSource 'Launch-QiuAi-design.cmd') -Destination $StageDir
  Copy-Item -LiteralPath (Join-Path $runtimeSource 'Start-QiuAi-design.ps1') -Destination $supportDir
  Copy-Item -LiteralPath (Join-Path $runtimeSource 'Stop-QiuAi-design.ps1') -Destination $supportDir
  Copy-Item -LiteralPath (Join-Path $runtimeSource 'README-install.txt') -Destination $StageDir

  if ($IncludeRuntime) {
    $runtimeDir = Join-Path $StageDir 'runtime'
    $packageDir = Join-Path $runtimeDir 'packages'
    New-Item -ItemType Directory -Force -Path $runtimeDir | Out-Null
    New-Item -ItemType Directory -Force -Path $packageDir | Out-Null
    Copy-Item -LiteralPath $WheelPath -Destination $packageDir
    Copy-Item -LiteralPath $RequirementsPath -Destination (Join-Path $runtimeDir 'runtime-requirements.txt')
  }

  if ($IncludePython) {
    $pythonDir = Join-Path $StageDir 'python'
    Invoke-Robocopy -Source $portablePython -Destination $pythonDir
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

function Copy-PatchmatchRuntimeAssets {
  param(
    [Parameter(Mandatory = $true)]
    [string]$VenvDir
  )

  $targetDir = Join-Path $VenvDir 'Lib\site-packages\patchmatch'
  $requiredFiles = @(
    'libpatchmatch_windows_amd64.dll',
    'opencv_world460.dll'
  )

  Write-Step 'Seeding patchmatch runtime assets'
  foreach ($file in $requiredFiles) {
    $sourcePath = Join-Path $patchmatchSeedDir $file
    $targetPath = Join-Path $targetDir $file

    if (-not (Test-Path -LiteralPath $sourcePath)) {
      throw "Patchmatch runtime asset not found: $sourcePath"
    }
    if (-not (Test-Path -LiteralPath $targetDir)) {
      throw "Patchmatch target directory not found: $targetDir"
    }

    Copy-Item -LiteralPath $sourcePath -Destination $targetPath -Force
  }
}

Write-Step 'Preparing folders'
Reset-Dir -Path $buildRoot
New-Item -ItemType Directory -Force -Path $packageRoot | Out-Null

$userGuide = Get-ChildItem -LiteralPath $docsDir -Filter '*.txt' | Sort-Object Name | Select-Object -First 1
if ($null -eq $userGuide) {
  throw "User install guide not found under: $docsDir"
}

Write-Step 'Building application wheel'
& $uv build --wheel | Out-Host
$wheel = Get-ChildItem -LiteralPath (Join-Path $repoRoot 'dist') -Filter 'invokeai-*.whl' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($null -eq $wheel) {
  throw 'Wheel build failed'
}

Write-Step 'Reading application version'
$version = & (Join-Path $repoRoot '.venv\Scripts\python.exe') -c "from invokeai.version import __version__; print(__version__)"
$version = $version.Trim()

$requirementsPath = Join-Path $buildRoot 'runtime-requirements.txt'
Write-Step 'Exporting runtime requirements'
& $uv export --extra cuda --no-editable --no-emit-project --no-hashes --output-file $requirementsPath | Out-Host

Write-Step 'Staging offline installer files'
Reset-Dir -Path $offlineStage
Reset-Dir -Path $offlineBundle
Reset-Dir -Path $offlineRuntime
Copy-StageCommon -StageDir $offlineStage -WheelPath $wheel.FullName -RequirementsPath $requirementsPath -IncludePython $false -IncludeRuntime $false

$payloadRoot = Join-Path $offlineBundle 'payload'
New-Item -ItemType Directory -Force -Path $payloadRoot | Out-Null
Invoke-Robocopy -Source $portablePython -Destination (Join-Path $offlineRuntime 'python')

Write-Step 'Creating offline virtual environment'
& (Join-Path $offlineRuntime 'python\python.exe') -m venv (Join-Path $offlineRuntime 'venv') | Out-Host
& (Join-Path $offlineRuntime 'venv\Scripts\python.exe') -m pip install --upgrade pip | Out-Host

Write-Step 'Installing offline runtime dependencies'
& (Join-Path $offlineRuntime 'venv\Scripts\python.exe') -m pip install `
  --prefer-binary `
  --extra-index-url 'https://download.pytorch.org/whl/cu128' `
  -r $requirementsPath | Out-Host

Write-Step 'Installing offline application wheel'
& (Join-Path $offlineRuntime 'venv\Scripts\python.exe') -m pip install --no-deps $wheel.FullName | Out-Host

Copy-PatchmatchRuntimeAssets -VenvDir (Join-Path $offlineRuntime 'venv')

Write-Step 'Copying offline payload runtime'
Invoke-Robocopy -Source (Join-Path $offlineRuntime 'python') -Destination (Join-Path $payloadRoot 'python')
Invoke-Robocopy -Source (Join-Path $offlineRuntime 'venv') -Destination (Join-Path $payloadRoot 'venv')
Copy-Item -LiteralPath (Join-Path $runtimeSource 'README-install.txt') -Destination $offlineBundle
Copy-Item -LiteralPath $userGuide.FullName -Destination $offlineBundle

$offlineExe = Join-Path $offlineBundle 'QiuAi-design-Offline-Setup.exe'
$offlineDir = Join-Path $packageRoot 'QiuAi-design-Offline-Full'
$legacyOfflineZip = Join-Path $packageRoot 'QiuAi-design-Offline-Package.zip'
$legacyOnlineExe = Join-Path $packageRoot 'QiuAi-design-Online-Setup.exe'

Write-Step 'Building offline installer'
& $makensis /V2 "/DAPP_VERSION=$version" "/DSTAGE_DIR=$offlineStage" "/DOUTPUT_FILE=$offlineExe" $offlineInstallerScript | Out-Host

if (Test-Path -LiteralPath $offlineDir) {
  Remove-Item -LiteralPath $offlineDir -Recurse -Force
}
if (Test-Path -LiteralPath $legacyOfflineZip) {
  Remove-Item -LiteralPath $legacyOfflineZip -Force
}
if (Test-Path -LiteralPath $legacyOnlineExe) {
  Remove-Item -LiteralPath $legacyOnlineExe -Force
}

Write-Step 'Copying offline full package'
New-Item -ItemType Directory -Force -Path $offlineDir | Out-Null
Get-ChildItem -LiteralPath $offlineBundle -Force | ForEach-Object {
  Copy-Item -LiteralPath $_.FullName -Destination $offlineDir -Recurse -Force
}

Write-Step 'Windows packages completed'
Write-Host "Offline package: $offlineDir"
