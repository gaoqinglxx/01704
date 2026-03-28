@echo off
setlocal enabledelayedexpansion

echo ========================================
echo   Plane War - Windows Launcher
echo ========================================
echo.

set "SCRIPT_DIR=%~dp0"
set "PROJECT_ROOT=%SCRIPT_DIR%"
set "GAME_DIR=%PROJECT_ROOT%game"
set "BUILD_DIR=%GAME_DIR%\build"
set "QT_PATH="

echo [1/4] Checking system environment...
echo.

echo     Checking CMake...
where cmake >nul 2>&1
if %errorlevel% neq 0 (
    echo     [!] CMake is not installed
    set "NEED_INSTALL=1"
    set "NEED_CMAKE=1"
) else (
    for /f "tokens=3" %%v in ('cmake --version 2^>^&1 ^| findstr /i "version"') do (
        echo     [OK] CMake: %%v
    )
)

echo     Checking C++ compiler...
set "HAS_COMPILER=0"
where cl >nul 2>&1
if %errorlevel% equ 0 (
    echo     [OK] Visual Studio compiler is installed
    set "HAS_COMPILER=1"
    set "USE_VS=1"
) else (
    where g++ >nul 2>&1
    if %errorlevel% equ 0 (
        echo     [OK] MinGW G++ is installed
        set "HAS_COMPILER=1"
        set "USE_MINGW=1"
    ) else (
        echo     [!] C++ compiler is not installed
        set "NEED_INSTALL=1"
        set "NEED_COMPILER=1"
    )
)

echo     Checking Qt6...
call :find_qt
if "%QT_PATH%"=="" (
    echo     [!] Qt6 is not installed
    set "NEED_INSTALL=1"
    set "NEED_QT=1"
) else (
    echo     [OK] Qt6: %QT_PATH%
)

echo.

if defined NEED_INSTALL (
    echo ========================================
    echo   The following dependencies are needed:
    echo ========================================
    echo.
    if defined NEED_CMAKE echo     - CMake (build tool)
    if defined NEED_COMPILER echo     - Visual Studio Build Tools (C++ compiler)
    if defined NEED_QT echo     - Qt6 (GUI framework)
    echo.
    echo Please install the dependencies first
    echo.
    echo Installation Guides:
    echo   CMake: https://cmake.org/download/
    echo   Visual Studio: https://visualstudio.microsoft.com/downloads/
    echo   Qt6: https://www.qt.io/download-qt-installer
    echo.
    pause
    exit /b 1
)

echo.
echo ========================================
echo   Building the game
echo ========================================
echo.

set "EXE_PATH=%BUILD_DIR%\bin\Release\PlaneWar.exe"
if not exist "%EXE_PATH%" set "EXE_PATH=%BUILD_DIR%\bin\PlaneWar.exe"

if exist "%EXE_PATH%" (
    echo [OK] Game already built, skipping
    goto :run_game
)

if not exist "%BUILD_DIR%" mkdir "%BUILD_DIR%"
cd /d "%BUILD_DIR%"

set "GENERATOR="
if defined USE_VS (
    set "GENERATOR=Visual Studio 17 2022"
) else if defined USE_MINGW (
    set "GENERATOR=MinGW Makefiles"
) else (
    set "GENERATOR=Visual Studio 17 2022"
)

echo [2/4] Configuring CMake...
cmake .. -G "%GENERATOR%" -A x64 -DCMAKE_PREFIX_PATH="%QT_PATH%" -DCMAKE_BUILD_TYPE=Release
if %errorlevel% neq 0 (
    echo [ERROR] CMake configuration failed
    pause
    exit /b 1
)

echo.
echo [3/4] Compiling (this may take a few minutes)...
cmake --build . --config Release --parallel
if %errorlevel% neq 0 (
    echo [ERROR] Compilation failed
    pause
    exit /b 1
)

echo [OK] Build successful!

echo.
echo [4/4] Deploying runtime libraries...
set "EXE_DIR=%BUILD_DIR%\bin\Release"
if not exist "%EXE_DIR%" set "EXE_DIR=%BUILD_DIR%\bin"

if exist "%QT_PATH%\bin\windeployqt.exe" (
    "%QT_PATH%\bin\windeployqt.exe" "%EXE_DIR%\PlaneWar.exe" --no-translations >nul 2>&1
    echo [OK] Qt runtime libraries deployed
)

:run_game
echo.
echo ========================================
echo   Launching the game
echo ========================================
echo.
echo   Game Controls:
echo.
echo     Move     Arrow Keys / WASD
echo     Shoot    Spacebar
echo     Bomb     B Key
echo     Pause    ESC / P Key
echo.
echo ========================================
echo.

set "EXE_PATH=%BUILD_DIR%\bin\Release\PlaneWar.exe"
if not exist "%EXE_PATH%" set "EXE_PATH=%BUILD_DIR%\bin\PlaneWar.exe"

if exist "%EXE_PATH%" (
    echo [OK] Launching the game...
    start "" "%EXE_PATH%"
    echo [OK] Game launched!
) else (
    echo [ERROR] Cannot find game executable
    pause
    exit /b 1
)

echo.
echo Press any key to exit...
pause >nul
exit /b 0

:find_qt
set "QT_PATH="

where qmake >nul 2>&1
if %errorlevel% equ 0 (
    for /f "delims=" %%a in ('where qmake') do (
        set "QT_BIN=%%~dpa"
        set "QT_PATH=!QT_BIN:~0,-4!"
        goto :eof
    )
)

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
