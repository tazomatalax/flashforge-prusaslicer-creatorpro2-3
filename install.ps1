$ErrorActionPreference = 'Stop'

$RepoRawBase = 'https://raw.githubusercontent.com/tazomatalax/flashforge-prusaslicer-creatorpro2-3/main'

function Step($Message) {
    Write-Host "[INFO] $Message" -ForegroundColor Cyan
}

function Ok($Message) {
    Write-Host "[ OK ] $Message" -ForegroundColor Green
}

function Fail($Message) {
    Write-Host "[FAIL] $Message" -ForegroundColor Red
    exit 1
}

Step "Installing FlashForge Creator Pro 2/3 profiles for PrusaSlicer"

$PrusaDir = Join-Path $env:APPDATA 'PrusaSlicer'
if (-not (Test-Path $PrusaDir)) {
    Fail "PrusaSlicer config folder not found at '$PrusaDir'. Launch PrusaSlicer once, then rerun this installer."
}
Ok "Found PrusaSlicer config folder"

$ScriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$VendorSrc = Join-Path $ScriptDir 'vendor'
$PostSrc = Join-Path $ScriptDir 'post-processor'

$HasLocalPayload = 
    (Test-Path (Join-Path $VendorSrc 'FlashForge.ini')) -and
    (Test-Path (Join-Path $VendorSrc 'FlashForge.idx')) -and
    (Test-Path (Join-Path $PostSrc 'ff-creator-post-processor.py'))

if ($HasLocalPayload) {
    Ok "Installer payload found locally"
}
else {
    Step "Local payload not found; downloading installer payload from GitHub"
    New-Item -ItemType Directory -Path $VendorSrc -Force | Out-Null
    New-Item -ItemType Directory -Path $PostSrc -Force | Out-Null

    try {
        Invoke-WebRequest -Uri "$RepoRawBase/vendor/FlashForge.ini" -OutFile (Join-Path $VendorSrc 'FlashForge.ini') -UseBasicParsing
        Invoke-WebRequest -Uri "$RepoRawBase/vendor/FlashForge.idx" -OutFile (Join-Path $VendorSrc 'FlashForge.idx') -UseBasicParsing
        Invoke-WebRequest -Uri "$RepoRawBase/post-processor/ff-creator-post-processor.py" -OutFile (Join-Path $PostSrc 'ff-creator-post-processor.py') -UseBasicParsing
    }
    catch {
        Fail "Failed to download installer payload from GitHub: $($_.Exception.Message)"
    }

    Ok "Installer payload downloaded"
}

Step "Locating Python 3"
$PythonExe = $null

$Candidates = New-Object System.Collections.Generic.List[string]

try {
    $py = Get-Command py -ErrorAction Stop
    $resolved = & $py.Source -3 -c "import sys; print(sys.executable)" 2>$null
    if ($resolved -and (Test-Path $resolved)) { [void]$Candidates.Add($resolved) }
} catch {}

foreach ($cmdName in @('python', 'python3')) {
    try {
        $cmd = Get-Command $cmdName -ErrorAction Stop
        if ($cmd.Source -and (Test-Path $cmd.Source)) { [void]$Candidates.Add($cmd.Source) }
    } catch {}
}

foreach ($ver in @('313','312','311','310','39')) {
    [void]$Candidates.Add("$env:LOCALAPPDATA\Programs\Python\Python$ver\python.exe")
    [void]$Candidates.Add("C:\Python$ver\python.exe")
}

foreach ($candidate in $Candidates | Select-Object -Unique) {
    if (-not (Test-Path $candidate)) { continue }
    try {
        $versionOutput = & $candidate --version 2>&1
        if ("$versionOutput" -match '^Python 3') {
            $PythonExe = (Resolve-Path $candidate).Path
            break
        }
    } catch {}
}

if (-not $PythonExe) {
    Fail "Python 3 was not found. Install Python 3 and rerun this script."
}
Ok "Using Python: $PythonExe"

Step "Checking Pillow"
& $PythonExe -c "import PIL" 2>$null
if ($LASTEXITCODE -ne 0) {
    Step "Installing Pillow"
    & $PythonExe -m pip install --upgrade pip
    if ($LASTEXITCODE -ne 0) { Fail "Failed to upgrade pip" }
    & $PythonExe -m pip install Pillow
    if ($LASTEXITCODE -ne 0) { Fail "Failed to install Pillow" }
}
Ok "Pillow is available"

Step "Creating PrusaSlicer target directories"
$VendorDest = Join-Path $PrusaDir 'vendor'
$VendorCacheDest = Join-Path $VendorDest 'FlashForge'
$PostDest = Join-Path $PrusaDir 'post-processor'
foreach ($dir in @($VendorDest, $VendorCacheDest, $PostDest)) {
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
}
Ok "Directories ready"

Step "Copying profile files"
Copy-Item (Join-Path $VendorSrc 'FlashForge.ini') (Join-Path $VendorDest 'FlashForge.ini') -Force
Copy-Item (Join-Path $VendorSrc 'FlashForge.idx') (Join-Path $VendorDest 'FlashForge.idx') -Force
Copy-Item (Join-Path $PostSrc 'ff-creator-post-processor.py') (Join-Path $PostDest 'ff-creator-post-processor.py') -Force
Ok "Files copied"

Step "Configuring PrusaSlicer post-process command"
$IniPath = Join-Path $VendorDest 'FlashForge.ini'
$InstalledPostProcessor = Join-Path $PostDest 'ff-creator-post-processor.py'
$EscapedPython = $PythonExe.Replace('\', '\\')
$EscapedScript = $InstalledPostProcessor.Replace('\', '\\')
$PostProcessLine = 'post_process = "' + $EscapedPython + '" "' + $EscapedScript + '"'

$IniContent = Get-Content $IniPath -Raw
$IniContent = [System.Text.RegularExpressions.Regex]::Replace($IniContent, '(?m)^post_process\s*=\s*.*$', $PostProcessLine)
Set-Content -Path $IniPath -Value $IniContent -Encoding UTF8
Ok "post_process path updated"

Write-Host ''
Write-Host 'Done.' -ForegroundColor Green
Write-Host ''
Write-Host 'Next steps:' -ForegroundColor Yellow
Write-Host '  1. Open or restart PrusaSlicer'
Write-Host '  2. Go to Configuration > Configuration Wizard'
Write-Host '  3. Under Other Vendors, enable FlashForge'
Write-Host '  4. Select Creator Pro 2 or Creator Pro 3 presets'
Write-Host '  5. Slice normally; output will be written as .gx'
Write-Host ''
Write-Host 'Tip: the post-processor runs automatically, so PrusaSlicer will produce printer-ready .gx files.' -ForegroundColor DarkGray
