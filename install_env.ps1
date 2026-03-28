# Aircraft Battle Development Environment Installer

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Aircraft Battle - Development Environment Installer" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check if running as administrator
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "Warning: It's recommended to run this script as Administrator" -ForegroundColor Yellow
    Write-Host ""
}

# Function to check if a command exists
function Test-Command {
    param($command)
    $exists = $null -ne (Get-Command $command -ErrorAction SilentlyContinue)
    return $exists
}

# Check if winget is available
if (-not (Test-Command "winget")) {
    Write-Host "Error: winget is not available" -ForegroundColor Red
    Write-Host "Please install App Installer from Microsoft Store:" -ForegroundColor Yellow
    Write-Host "https://www.microsoft.com/p/app-installer/9nblggh4nns1" -ForegroundColor Cyan
    Read-Host "Press Enter to exit"
    exit 1
}

Write-Host "[1/4] Installing CMake..." -ForegroundColor Green
Write-Host "----------------------------------------" -ForegroundColor Gray
if (Test-Command "cmake") {
    Write-Host "CMake is already installed" -ForegroundColor Green
} else {
    winget install --id Kitware.CMake --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -eq 0) {
        Write-Host "CMake installed successfully" -ForegroundColor Green
    } else {
        Write-Host "CMake installation may need manual intervention" -ForegroundColor Yellow
    }
}
Write-Host ""

Write-Host "[2/4] Installing Visual Studio Build Tools..." -ForegroundColor Green
Write-Host "----------------------------------------" -ForegroundColor Gray
$vsPath = "C:\Program Files\Microsoft Visual Studio\2022\BuildTools\MSBuild\Current\Bin\MSBuild.exe"
if (Test-Path $vsPath) {
    Write-Host "Visual Studio Build Tools is already installed" -ForegroundColor Green
} else {
    Write-Host "Note: This may take 10-30 minutes depending on your internet speed" -ForegroundColor Yellow
    winget install --id Microsoft.VisualStudio.2022.BuildTools --override "--wait --quiet --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended" --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Visual Studio Build Tools installed successfully" -ForegroundColor Green
    } else {
        Write-Host "Visual Studio Build Tools installation may need manual intervention" -ForegroundColor Yellow
    }
}
Write-Host ""

Write-Host "[3/4] Installing Qt 6..." -ForegroundColor Green
Write-Host "----------------------------------------" -ForegroundColor Gray
$qtPaths = @("C:\Qt\6.*\mingw_64\bin\qmake.exe", "C:\Qt\6.*\msvc2019_64\bin\qmake.exe")
$qtFound = $false
foreach ($path in $qtPaths) {
    if (Test-Path $path) {
        Write-Host "Qt 6 is already installed" -ForegroundColor Green
        $qtFound = $true
        break
    }
}

if (-not $qtFound) {
    Write-Host "Downloading Qt Online Installer..." -ForegroundColor Yellow
    $installerPath = "$env:TEMP\qt-installer.exe"
    try {
        Invoke-WebRequest -Uri "https://download.qt.io/official_releases/online_installers/qt-unified-windows-x64-online.exe" -OutFile $installerPath -UseBasicParsing
        Write-Host "Starting Qt Installer..." -ForegroundColor Yellow
        Write-Host "Please install Qt 6.5.x or later with MinGW 64-bit component" -ForegroundColor Cyan
        Write-Host "Recommended: Qt 6.5.x + MinGW 64-bit" -ForegroundColor Cyan
        Start-Process -FilePath $installerPath
        Write-Host ""
        Write-Host "After Qt installation completes, please add Qt to PATH" -ForegroundColor Yellow
        Write-Host "Example: C:\Qt\6.5.x\mingw_64\bin" -ForegroundColor Cyan
    } catch {
        Write-Host "Failed to download Qt installer" -ForegroundColor Red
        Write-Host "Please download Qt from: https://www.qt.io/download-qt-installer" -ForegroundColor Yellow
    }
}
Write-Host ""

Write-Host "[4/4] Next Steps..." -ForegroundColor Green
Write-Host "----------------------------------------" -ForegroundColor Gray
Write-Host "1. Wait for all installations to complete" -ForegroundColor White
Write-Host "2. Restart your terminal/command prompt" -ForegroundColor White
Write-Host "3. Run: check_env.bat to verify installations" -ForegroundColor White
Write-Host "4. Run: start.bat to build and run the game" -ForegroundColor White
Write-Host ""

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Installation process started!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Read-Host "Press Enter to exit"
