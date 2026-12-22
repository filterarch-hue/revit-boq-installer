# Revit BOQ RMUTI - Public OTA Bootstrapper (clones Private repository via Git)
# Usage:
#   irm https://raw.githubusercontent.com/filterarch-hue/revit-boq-installer/main/install_ota.ps1 | iex

$ErrorActionPreference = "Stop"

$RepoUrl = if ($env:REVIT_BOQ_REPO_URL) { $env:REVIT_BOQ_REPO_URL } else { "https://github.com/filterarch-hue/REVIT-BOQ-RMUTI.git" }
$Branch = if ($env:REVIT_BOQ_BRANCH) { $env:REVIT_BOQ_BRANCH } else { "main" }
$InstallDir = if ($env:REVIT_BOQ_INSTALL_DIR) { $env:REVIT_BOQ_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA "RMUTI-Revit-BOQ\app" }

Write-Host "===============================================================" -ForegroundColor Cyan
Write-Host "  Revit BOQ RMUTI - OTA Installer & Updater (Git + pyRevit + MCP)" -ForegroundColor Cyan
Write-Host "  Repo   : $RepoUrl"
Write-Host "  Branch : $Branch"
Write-Host "  Target : $InstallDir"
Write-Host "===============================================================" -ForegroundColor Cyan
Write-Host ""

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Error "ไม่พบ git ในระบบ กรุณาติดตั้ง Git for Windows: https://git-scm.com/download/win"
    return
}

$parentDir = Split-Path -Parent $InstallDir
if (-not (Test-Path $parentDir)) {
    New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
}

if (Test-Path (Join-Path $InstallDir ".git")) {
    Write-Host "[1/3] พบโฟลเดอร์ติดตั้งเดิม กำลังอัปเดตโค้ด OTA (git pull)..." -ForegroundColor Yellow
    Push-Location $InstallDir
    try {
        git fetch origin
        git checkout $Branch
        git pull --ff-only origin $Branch
    } finally {
        Pop-Location
    }
} else {
    Write-Host "[1/3] กำลังดาวน์โหลดโค้ดจาก Private GitHub (หากเป็นครั้งแรกจะเด้งหน้าต่างล็อกอิน)..." -ForegroundColor Yellow
    git clone --branch $Branch $RepoUrl $InstallDir
}

Write-Host "[2/3] กำลังเชื่อมต่อ Extension เข้ากับ pyRevit..." -ForegroundColor Yellow
if (Get-Command pyrevit -ErrorAction SilentlyContinue) {
    $extPath = Join-Path $InstallDir "extension"
    pyrevit extensions paths add $extPath
    pyrevit caches clear --all
} else {
    Write-Warning "ไม่พบคำสั่ง pyrevit ในระบบ กรุณาติดตั้ง pyRevit แล้วรัน install.bat ภายหลัง"
}

Write-Host "[3/3] กำลังติดตั้งและลงทะเบียน revit-boq AI MCP Server..." -ForegroundColor Yellow
if (Get-Command python -ErrorAction SilentlyContinue) {
    python -c "import mcp" 2>$null
    if ($LASTEXITCODE -ne 0) {
        python -m pip install "mcp>=1.0"
    }
    $regScript = Join-Path $InstallDir "tools\register_revit_boq_mcp.py"
    if (Test-Path $regScript) {
        python $regScript --repo-root $InstallDir
    }
} else {
    Write-Warning "ไม่พบ Python ใน PATH จึงข้ามการลงทะเบียน AI MCP Server"
}

Write-Host ""
Write-Host "===============================================================" -ForegroundColor Green
Write-Host "  ติดตั้ง/อัปเดตแบบ OTA สำเร็จแล้ว!" -ForegroundColor Green
Write-Host "  - ใน Revit: กด Reload บนแท็บ pyRevit หรือเปิด Revit ใหม่"
Write-Host "  - ใน AI Client: รีโหลด MCP ใน Antigravity / Claude / Codex"
Write-Host "===============================================================" -ForegroundColor Green
