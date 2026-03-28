@echo off
setlocal enabledelayedexpansion

REM Set UTF-8 encoding
chcp 65001 >nul

REM ==============================================================
REM  Plane War - Windows Quick Start Script
REM  Auto detect environment, install dependencies, build and run
REM  
REM  Usage: Double-click to run
REM ==============================================================

REM Color setup - simplified for better compatibility
set "GREEN="
set "RED="
set "YELLOW="
set "CYAN="
set "PURPLE="
set "WHITE="
set "NC="

REM Try to enable ANSI color support
for /f "delims=" %%a in ('echo prompt $E ^| cmd') do set "ESC=%%a"
if not "!ESC!"=="" (
    set "GREEN=!ESC![92m"
    set "RED=!ESC![91m"
    set "YELLOW=!ESC![93m"
    set "CYAN=!ESC![96m"
    set "PURPLE=!ESC![95m"
    set "WHITE=!ESC![97m"
    set "NC=!ESC![0m"
) else (
    set "GREEN="
    set "RED="
    set "YELLOW="
    set "CYAN="
    set "PURPLE="
    set "WHITE="
    set "NC="
)

REM Path configuration
set "SCRIPT_DIR=%~dp0"
set "PROJECT_ROOT=%SCRIPT_DIR%"
set "GAME_DIR=%PROJECT_ROOT%game"
set "BUILD_DIR=%GAME_DIR%\build"
set "QT_PATH="
set "NEED_INSTALL=0"

REM Print banner
cls
echo.
echo %PURPLE%    +===================================================================+%NC%
echo %PURPLE%    |                                                                   |%NC%
echo %PURPLE%    |      ______ __       _____ ___   __ ______                        |%NC%
echo %PURPLE%    |      |  ___| |     |  _  | | |  | |  ___|                        |%NC%
echo %PURPLE%    |      | |__ | |     | | | | | |  | | |__                          |%NC%
echo %PURPLE%    |      |  __|| |     | | | | | |  | |  __|                         |%NC%
echo %PURPLE%    |      | |   | |____ | |_| | | |__| | |___                         |%NC%
echo %PURPLE%    |      |_|   |______|_____/ |_____/|_____|                        |%NC%
echo %PURPLE%    |                                                                   |%NC%
echo %PURPLE%    |      __    __  ___  ______                                       |%NC%
echo %PURPLE%    |      | |  | | / _ \ |  _  \                                      |%NC%
echo %PURPLE%    |      | |  | |/ /_\ \| | | |                                      |%NC%
echo %PURPLE%    |      | |/\| ||  _  || | | |                                      |%NC%
echo %PURPLE%    |      \  /\  /| | | || |/ /                                       |%NC%
echo %PURPLE%    |       \/  \/ |_| |_/|___/                                        |%NC%
echo %PURPLE%    |                                                                   |%NC%
echo %PURPLE%    |                  Plane War - Windows Quick Start                 |%NC%
echo %PURPLE%    |                                                                   |%NC%
echo %PURPLE%    +===================================================================+%NC%
echo.

REM ==============================================================
REM  Check System Environment
REM ==============================================================
echo %CYAN%[1/4]%NC%  Checking system environment...
echo.

REM Check CMake
echo     Checking CMake...
where cmake >nul 2>&1
if %errorlevel% neq 0 (
    echo     %YELLOW%[!] CMake not installed%NC%
    set "NEED_INSTALL=1"
    set "NEED_CMAKE=1"
) else (
    for /f "tokens=3" %%v in ('cmake --version ^| findstr /i "version"') do (
        echo     %GREEN%[√] CMake: %%v%NC%
    )
)

REM Check compiler
echo     Checking C++ compiler...
set "HAS_COMPILER=0"
where cl >nul 2>&1
if %errorlevel% equ 0 (
    echo     %GREEN%[√] Visual Studio compiler installed%NC%
    set "HAS_COMPILER=1"
    set "USE_VS=1"
) else (
    where g++ >nul 2>&1
    if %errorlevel% equ 0 (
        echo     %GREEN%[√] MinGW G++ installed%NC%
        set "HAS_COMPILER=1"
        set "USE_MINGW=1"
    ) else (
        echo     %YELLOW%[!] C++ compiler not installed%NC%
        set "NEED_INSTALL=1"
        set "NEED_COMPILER=1"
    )
)

REM Check Qt
echo     Checking Qt6...
call :find_qt
if "%QT_PATH%"=="" (
    echo     %YELLOW%[!] Qt6 not installed%NC%
    set "NEED_INSTALL=1"
    set "NEED_QT=1"
) else (
    echo     %GREEN%[√] Qt6: %QT_PATH%%NC%
)

echo.

REM ==============================================================
REM  Install Missing Dependencies
REM ==============================================================
if %NEED_INSTALL% equ 1 (
    echo %WHITE%=================================================================%NC%
    echo %WHITE%  Need to install the following dependencies:%NC%
    echo %WHITE%=================================================================%NC%
    echo.
    if defined NEED_CMAKE echo     - CMake (build tool)
    if defined NEED_COMPILER echo     - Visual Studio Build Tools (C++ compiler)
    if defined NEED_QT echo     - Qt6 (GUI framework)
    echo.
    
    REM Check winget
    powershell -Command "Get-Command winget -ErrorAction SilentlyContinue" >nul 2>&1
    if %errorlevel% equ 0 (
        echo %CYAN%winget detected, can auto-install dependencies%NC%
        echo.
        
        REM Check for non-interactive environment
        set "INSTALL_CHOICE=Y"
        echo %CMDCMDLINE% | findstr /i /c:" /c " >nul 2>&1
        if %errorlevel% neq 0 (
            REM Interactive environment, ask user
            set /p "INSTALL_CHOICE=Auto-install? [Y/n]: "
            if /i "!INSTALL_CHOICE!"=="" set "INSTALL_CHOICE=Y"
        ) else (
            REM Non-interactive environment, auto-install
            echo %CYAN%Non-interactive environment detected, auto-installing...%NC%
        )
        
        if /i "!INSTALL_CHOICE!"=="Y" (
            call :install_deps_winget
        ) else (
            call :show_manual_install
            pause
            exit /b 1
        )
    ) else (
        echo %YELLOW%winget not detected, please install dependencies manually%NC%
        call :show_manual_install
        pause
        exit /b 1
    )
)

REM ==============================================================
REM  Build Game
REM ==============================================================
echo.
echo %WHITE%=================================================================%NC%
echo %WHITE%  Building Game%NC%
echo %WHITE%=================================================================%NC%
echo.

REM Re-detect Qt (might have just been installed)
if "%QT_PATH%"=="" call :find_qt
if "%QT_PATH%"=="" (
    echo %RED%[Error] Qt not found, cannot build%NC%
    pause
    exit /b 1
)

REM Check if already built
set "EXE_PATH=%BUILD_DIR%\bin\Release\PlaneWar.exe"
if not exist "%EXE_PATH%" set "EXE_PATH=%BUILD_DIR%\bin\PlaneWar.exe"

if exist "%EXE_PATH%" (
    echo %GREEN%[√] Game already built, skipping%NC%
    goto :run_game
)

REM Create build directory
if not exist "%BUILD_DIR%" mkdir "%BUILD_DIR%"
cd /d "%BUILD_DIR%"

REM Determine generator
set "GENERATOR="
if defined USE_VS (
    set "GENERATOR=Visual Studio 17 2022"
) else if defined USE_MINGW (
    set "GENERATOR=MinGW Makefiles"
) else (
    REM Default to VS
    set "GENERATOR=Visual Studio 17 2022"
)

echo %CYAN%[2/4]%NC%  Configuring CMake...
cmake .. -G "%GENERATOR%" -A x64 -DCMAKE_PREFIX_PATH="%QT_PATH%" -DCMAKE_BUILD_TYPE=Release
if %errorlevel% neq 0 (
    echo %RED%[Error] CMake configuration failed%NC%
    pause
    exit /b 1
)

echo.
echo %CYAN%[3/4]%NC%  Compiling (this may take a few minutes)...
cmake --build . --config Release --parallel
if %errorlevel% neq 0 (
    echo %RED%[Error] Compilation failed%NC%
    pause
    exit /b 1
)

echo %GREEN%[√] Build successful!%NC%

REM Deploy Qt DLLs
echo.
echo %CYAN%[4/4]%NC%  Deploying runtime libraries...
set "EXE_DIR=%BUILD_DIR%\bin\Release"
if not exist "%EXE_DIR%" set "EXE_DIR=%BUILD_DIR%\bin"

if exist "%QT_PATH%\bin\windeployqt.exe" (
    "%QT_PATH%\bin\windeployqt.exe" "%EXE_DIR%\PlaneWar.exe" --no-translations >nul 2>&1
    echo %GREEN%[√] Qt runtime libraries deployed%NC%
)

REM ==============================================================
REM  Run Game
REM ==============================================================
:run_game
echo.
echo %WHITE%=================================================================%NC%
echo %WHITE%  Starting Game%NC%
echo %WHITE%=================================================================%NC%
echo.
echo   %CYAN%Game Controls:%NC%
echo.
echo     %GREEN%Move%NC%     Arrow Keys / WASD
echo     %GREEN%Shoot%NC%    Spacebar
echo     %GREEN%Bomb%NC%     B Key
echo     %GREEN%Pause%NC%    ESC / P Key
echo.
echo %WHITE%=================================================================%NC%
echo.

set "EXE_PATH=%BUILD_DIR%\bin\Release\PlaneWar.exe"
if not exist "%EXE_PATH%" set "EXE_PATH=%BUILD_DIR%\bin\PlaneWar.exe"

if exist "%EXE_PATH%" (
    echo %GREEN%[√] Starting game...%NC%
    start "" "%EXE_PATH%"
    echo %GREEN%[√] Game started!%NC%
) else (
    echo %RED%[Error] Game executable not found%NC%
    pause
    exit /b 1
)

echo.
echo Press any key to exit...
pause >nul
exit /b 0

REM ==============================================================
REM  Function: Find Qt Installation Path
REM ==============================================================
:find_qt
set "QT_PATH="

REM First try to find qmake from environment variables or PATH
where qmake >nul 2>&1
if %errorlevel% equ 0 (
    for /f "delims=" %%a in ('where qmake') do (
        set "QT_BIN=%%~dpa"
        set "QT_PATH=!QT_BIN:~0,-4!"
        goto :eof
    )
)

REM Try to find from Qt default installation paths (support more versions)
for %%v in (6.8.0 6.7.0 6.6.0 6.5.0 6.4.0 6.3.0 6.2.0 6.1.0 6.0.0) do (
    for %%c in (msvc2022_64 msvc2019_64 mingw_64) do (
        set "CHECK_PATH=C:\Qt\%%v\%%c"
        if exist "!CHECK_PATH!\bin\qmake.exe" (
            set "QT_PATH=!CHECK_PATH!"
            goto :eof
        )
        set "CHECK_PATH=%USERPROFILE%\Qt\%%v\%%c"
        if exist "!CHECK_PATH!\bin\qmake.exe" (
            set "QT_PATH=!CHECK_PATH!"
            goto :eof
        )
        set "CHECK_PATH=D:\Qt\%%v\%%c"
        if exist "!CHECK_PATH!\bin\qmake.exe" (
            set "QT_PATH=!CHECK_PATH!"
            goto :eof
        )
        set "CHECK_PATH=E:\Qt\%%v\%%c"
        if exist "!CHECK_PATH!\bin\qmake.exe" (
            set "QT_PATH=!CHECK_PATH!"
            goto :eof
        )
    )
)

REM Try to find Qt installation in Program Files
if exist "C:\Program Files\Qt" (
    for /d %%d in ("C:\Program Files\Qt\*") do (
        for /f "tokens=1,2 delims=." %%a in ("%%~nd") do (
            if %%a geq 6 (
                for %%c in (msvc2022_64 msvc2019_64 mingw_64) do (
                    set "CHECK_PATH=%%d\%%c"
                    if exist "!CHECK_PATH!\bin\qmake.exe" (
                        set "QT_PATH=!CHECK_PATH!"
                        goto :eof
                    )
                )
            )
        )
    )
)

goto :eof

REM ==============================================================
REM  Function: Install Dependencies Using winget
REM ==============================================================
:install_deps_winget
echo.
echo %CYAN%Installing dependencies...%NC%
echo.

if defined NEED_CMAKE (
    echo Installing CMake...
    winget install Kitware.CMake --silent --accept-package-agreements --accept-source-agreements
)

if defined NEED_COMPILER (
    echo Installing Visual Studio Build Tools...
    winget install Microsoft.VisualStudio.2022.BuildTools --silent --accept-package-agreements --accept-source-agreements --override "--add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
    echo.
    echo %YELLOW%[!] Visual Studio Build Tools installed%NC%
    echo %YELLOW%    Please reopen the command prompt or restart your computer and run this script again%NC%
    pause
    exit /b 0
)

if defined NEED_QT (
    echo.
    echo %YELLOW%[!] Qt6 needs to be installed manually%NC%
    echo.
    echo     1. Visit: https://www.qt.io/download-qt-installer
    echo     2. Download Qt Online Installer
    echo     3. During installation select:
    echo        - Qt 6.5 or later
    echo        - MSVC 2019/2022 64-bit components
    echo     4. After installation, run this script again
    echo.
    start "" "https://www.qt.io/download-qt-installer"
    pause
    exit /b 0
)

echo %GREEN%[√] Dependencies installed successfully!%NC%
goto :eof

REM ==============================================================
REM  Function: Show Manual Installation Instructions
REM ==============================================================
:show_manual_install
echo.
echo %WHITE%=================================================================%NC%
echo %WHITE%  Please install the following dependencies manually:%NC%
echo %WHITE%=================================================================%NC%
echo.

if defined NEED_CMAKE (
    echo   %CYAN%CMake:%NC%
    echo     Download: https://cmake.org/download/
    echo     Check "Add CMake to PATH" during installation
    echo.
)

if defined NEED_COMPILER (
    echo   %CYAN%Visual Studio 2022:%NC%
    echo     Download: https://visualstudio.microsoft.com/downloads/
    echo     Install "Desktop development with C++" workload
    echo.
)

if defined NEED_QT (
    echo   %CYAN%Qt6:%NC%
    echo     Download: https://www.qt.io/download-qt-installer
    echo     Install Qt 6.5+ and MSVC 2019/2022 64-bit components
    echo.
)

echo   After installation, please run this script again
echo.
goto :eof
