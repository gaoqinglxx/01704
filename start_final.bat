@echo off
setlocal

REM ==============================================================
REM  Plane War - Windows Start Script (Final Version)
REM  Simple and reliable execution
REM ==============================================================

REM Set basic configuration
set "SCRIPT_DIR=%~dp0"
set "PROJECT_ROOT=%SCRIPT_DIR%"
set "GAME_DIR=%PROJECT_ROOT%game"
set "BUILD_DIR=%GAME_DIR%\build"

REM Clear screen
cls
echo.
echo ==============================================================
echo                           PLANE WAR
echo ==============================================================
echo.
echo  Starting Plane War game setup...
echo.

REM Check if game is already built
if exist "%BUILD_DIR%\bin\Release\PlaneWar.exe" (
    echo [OK] Game is already built
    echo.
    echo Starting game...
    start "" "%BUILD_DIR%\bin\Release\PlaneWar.exe"
    echo Game started successfully!
    echo.
    pause
    exit /b 0
)

if exist "%BUILD_DIR%\bin\PlaneWar.exe" (
    echo [OK] Game is already built
    echo.
    echo Starting game...
    start "" "%BUILD_DIR%\bin\PlaneWar.exe"
    echo Game started successfully!
    echo.
    pause
    exit /b 0
)

REM Check for required tools
echo Checking system requirements...
echo.

set "MISSING=0"

REM Check CMake
where cmake >nul 2>&1
if %errorlevel% equ 0 (
    echo [OK] CMake found
) else (
    echo [ERROR] CMake not found
    set "MISSING=1"
)

REM Check compiler
where cl >nul 2>&1
if %errorlevel% equ 0 (
    echo [OK] Visual Studio compiler found
    set "HAS_VS=1"
) else (
    where g++ >nul 2>&1
    if %errorlevel% equ 0 (
        echo [OK] MinGW compiler found
        set "HAS_MINGW=1"
    ) else (
        echo [ERROR] C++ compiler not found
        set "MISSING=1"
    )
)

REM Check Qt
where qmake >nul 2>&1
if %errorlevel% equ 0 (
    echo [OK] Qt found
) else (
    echo [ERROR] Qt not found
    set "MISSING=1"
)

echo.

if %MISSING% equ 1 (
    echo ==============================================================
    echo  MISSING DEPENDENCIES
    echo ==============================================================
    echo.
    echo Please install the following software:
    echo.
    echo 1. CMake: https://cmake.org/download/
    echo 2. Visual Studio 2022 (with C++ workload) or MinGW
    echo 3. Qt6: https://www.qt.io/download-qt-installer
    echo.
    echo After installing all dependencies, run this script again.
    echo.
    pause
    exit /b 1
)

echo.
echo ==============================================================
echo  BUILDING GAME
echo ==============================================================
echo.

REM Create build directory
if not exist "%BUILD_DIR%" mkdir "%BUILD_DIR%"
cd /d "%BUILD_DIR%"

REM Configure CMake
echo Configuring CMake...
if defined HAS_VS (
    cmake .. -G "Visual Studio 17 2022" -A x64 -DCMAKE_BUILD_TYPE=Release
) else (
    cmake .. -G "MinGW Makefiles" -DCMAKE_BUILD_TYPE=Release
)

if %errorlevel% neq 0 (
    echo [ERROR] CMake configuration failed
    pause
    exit /b 1
)

echo.
echo Compiling...
cmake --build . --config Release --parallel

if %errorlevel% neq 0 (
    echo [ERROR] Compilation failed
    pause
    exit /b 1
)

echo.
echo [OK] Build successful!
echo.

REM Try to deploy Qt libraries
if exist "bin\Release\PlaneWar.exe" (
    set "EXE_PATH=bin\Release\PlaneWar.exe"
) else (
    set "EXE_PATH=bin\PlaneWar.exe"
)

if exist "%EXE_PATH%" (
    echo Deploying Qt libraries...
    where windeployqt >nul 2>&1
    if %errorlevel% equ 0 (
        windeployqt "%EXE_PATH%" --no-translations >nul 2>&1
        echo [OK] Qt libraries deployed
    )
    
    echo.
    echo Starting game...
    start "" "%EXE_PATH%"
    echo Game started successfully!
) else (
    echo [ERROR] Game executable not found
)

echo.
pause
exit /b 0
