@echo off
echo ========================================
echo Aircraft Battle - Development Environment Installer
echo ========================================
echo.

echo [1/4] Installing CMake...
echo ----------------------------------------
winget install --id Kitware.CMake --accept-package-agreements --accept-source-agreements
if %errorlevel% neq 0 (
    echo CMake installation may need manual intervention
    echo Please follow the installation wizard
)
echo.

echo [2/4] Installing Visual Studio Build Tools...
echo ----------------------------------------
echo Note: This may take 10-30 minutes depending on your internet speed
winget install --id Microsoft.VisualStudio.2022.BuildTools --override "--wait --quiet --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended" --accept-package-agreements --accept-source-agreements
if %errorlevel% neq 0 (
    echo Visual Studio Build Tools installation may need manual intervention
    echo Please follow the installation wizard
)
echo.

echo [3/4] Installing Qt 6...
echo ----------------------------------------
echo Downloading Qt Online Installer...
powershell -Command "& {Invoke-WebRequest -Uri 'https://download.qt.io/official_releases/online_installers/qt-unified-windows-x64-online.exe' -OutFile 'qt-installer.exe' -UseBasicParsing}"
if exist qt-installer.exe (
    echo Starting Qt Installer...
    echo Please install Qt 6.5.x or later with MinGW 64-bit component
    echo Recommended: Qt 6.5.x + MinGW 64-bit
    start qt-installer.exe
    echo.
    echo After Qt installation completes, please add Qt to PATH
    echo Example: C:\Qt\6.5.x\mingw_64\bin
) else (
    echo Failed to download Qt installer
    echo Please download Qt from: https://www.qt.io/download-qt-installer
)
echo.

echo [4/4] Verifying installations...
echo ----------------------------------------
echo After all installations complete, please run: check_env.bat
echo.

echo ========================================
echo Installation process started!
echo ========================================
echo.
echo Please follow the installation wizards for each component
echo After all installations complete, restart your terminal
echo Then run: start.bat
echo.
pause
