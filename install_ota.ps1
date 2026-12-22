# Revit BOQ RMUTI - Public OTA Bootstrapper (clones Private repository via Git)
# Usage:
#   irm https://raw.githubusercontent.com/filterarch-hue/revit-boq-installer/main/install_ota.ps1 | iex

$ErrorActionPreference = "Continue"

$RepoUrl = if ($env:REVIT_BOQ_REPO_URL) { $env:REVIT_BOQ_REPO_URL } else { "https://github.com/filterarch-hue/REVIT-BOQ-RMUTI.git" }
$Branch = if ($env:REVIT_BOQ_BRANCH) { $env:REVIT_BOQ_BRANCH } else { "main" }
$InstallDir = if ($env:REVIT_BOQ_INSTALL_DIR) { $env:REVIT_BOQ_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA "RMUTI-Revit-BOQ\app" }

function Find-RealPython {
    $cmd = Get-Command python -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source -and ($cmd.Source -notlike "*\WindowsApps\*")) {
        $ver = & $cmd.Source --version 2>&1
        if ($LASTEXITCODE -eq 0 -and ("$ver" -match "Python 3\.")) {
            return $cmd.Source
        }
    }
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA "Programs\Python\Python313\python.exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\Python\Python312\python.exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\Python\Python311\python.exe"),
        "C:\Program Files\Python313\python.exe",
        "C:\Program Files\Python312\python.exe",
        "C:\Program Files\Python311\python.exe"
    )
    foreach ($p in $candidates) {
        if (Test-Path $p) {
            return $p
        }
    }
    return $null
}

Write-Host "===============================================================" -ForegroundColor Cyan
Write-Host "  Revit BOQ RMUTI - OTA Installer & Updater (Git + pyRevit + MCP)" -ForegroundColor Cyan
Write-Host "  Repo   : $RepoUrl"
Write-Host "  Branch : $Branch"
Write-Host "  Target : $InstallDir"
Write-Host "===============================================================" -ForegroundColor Cyan
Write-Host ""

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "[ERROR] git not found. Please install Git for Windows: https://git-scm.com/download/win" -ForegroundColor Red
    return
}

$parentDir = Split-Path -Parent $InstallDir
if (-not (Test-Path $parentDir)) {
    New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
}

if (Test-Path (Join-Path $InstallDir ".git")) {
    Write-Host "[1/3] Existing installation found. Pulling latest OTA updates..." -ForegroundColor Yellow
    Push-Location $InstallDir
    try {
        git fetch origin
        git checkout $Branch
        git pull --ff-only origin $Branch
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[ERROR] git pull failed. Please check network or GitHub access." -ForegroundColor Red
            return
        }
    } finally {
        Pop-Location
    }
} else {
    Write-Host "[1/3] Cloning private repository from GitHub (login prompt may appear)..." -ForegroundColor Yellow
    git clone --branch $Branch $RepoUrl $InstallDir
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[ERROR] git clone failed. Please verify your GitHub access to this private repo." -ForegroundColor Red
        return
    }
}

Write-Host "[2/3] Linking extension to pyRevit..." -ForegroundColor Yellow
if (Get-Command pyrevit -ErrorAction SilentlyContinue) {
    $extPath = Join-Path $InstallDir "extension"
    pyrevit extensions paths add $extPath
    pyrevit caches clear --all
} else {
    Write-Warning "pyrevit CLI not found. Install pyRevit and run install.bat later."
}

Write-Host "[3/3] Checking Python and registering revit-boq AI MCP Server..." -ForegroundColor Yellow
$pythonExe = Find-RealPython
if (-not $pythonExe) {
    Write-Host "Python 3.11+ not found. Installing Python 3.13 automatically via winget..." -ForegroundColor Yellow
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        winget install -e --id Python.Python.3.13 --silent --accept-package-agreements --accept-source-agreements
        $pythonExe = Find-RealPython
    }
}

if ($pythonExe) {
    Write-Host "Using Python: $pythonExe" -ForegroundColor Gray
    & $pythonExe -c "import mcp" 2>$null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Installing mcp package for AI MCP Server..." -ForegroundColor Yellow
        & $pythonExe -m pip install --disable-pip-version-check "mcp>=1.0"
    }
    $regScript = Join-Path $InstallDir "tools\register_revit_boq_mcp.py"
    if (Test-Path $regScript) {
        & $pythonExe $regScript --repo-root $InstallDir --python $pythonExe
    }
} else {
    Write-Warning "Could not auto-install Python. Please install Python 3.13 from https://www.python.org/downloads/ and re-run this OTA command."
}

Write-Host ""
Write-Host "===============================================================" -ForegroundColor Green
Write-Host "  OTA Install / Update Complete!" -ForegroundColor Green
Write-Host "  - In Revit: click Reload on the pyRevit tab or restart Revit"
Write-Host "  - In AI Client: reload MCP in Antigravity / Claude / Codex"
Write-Host "===============================================================" -ForegroundColor Green
