@echo off
setlocal enabledelayedexpansion

echo ========================================
echo   Aircraft Battle - Environment Checker
echo ========================================
echo.

echo Checking system environment...
echo.

set "ALL_OK=1"
set "COMPILER_OK=0"

echo [1/5] Checking CMake...
where cmake >nul 2>&1
if %errorlevel% neq 0 (
    echo     [!] CMake is not installed
    set "ALL_OK=0"
) else (
    for /f "tokens=3" %%v in ('cmake --version 2^>^&1 ^| findstr /i "version"') do (
        echo     [OK] CMake: %%v
    )
)

echo.
echo [2/5] Checking Visual Studio compiler...
where cl >nul 2>&1
if %errorlevel% neq 0 (
    echo     [!] Visual Studio compiler not found or not in PATH
    echo         Try: Run 'x64 Native Tools Command Prompt for VS 2022'
) else (
    echo     [OK] Visual Studio compiler is installed
    set "COMPILER_OK=1"
)

echo.
echo [3/5] Checking MinGW compiler (alternative)...
where g++ >nul 2>&1
if %errorlevel% neq 0 (
    echo     [!] MinGW compiler is not installed
) else (
    echo     [OK] MinGW compiler is installed
    set "COMPILER_OK=1"
)

echo.
echo [4/5] Checking Qt6 qmake...
where qmake >nul 2>&1
if %errorlevel% neq 0 (
    echo     [!] Qt6 qmake not found or not in PATH
    set "ALL_OK=0"
    
    rem Try to find Qt in common locations
    if exist "C:\Qt\6.*\mingw_64\bin\qmake.exe" (
        echo         [INFO] Qt6 found at C:\Qt\6.*\mingw_64\bin
        echo         Please add it to your PATH
    )
    if exist "C:\Qt\6.*\msvc2019_64\bin\qmake.exe" (
        echo         [INFO] Qt6 found at C:\Qt\6.*\msvc2019_64\bin
        echo         Please add it to your PATH
    )
) else (
    echo     [OK] Qt6 qmake is available
)

echo.
echo [5/5] Checking Qt6 CMake integration...
where cmake >nul 2>&1
if %errorlevel% equ 0 (
    cmake --find-package -DNAME=Qt6 -DCOMPILER_ID=MSVC -DLANGUAGE=CXX -DMODE=EXIST 2>nul
    if !errorlevel! equ 0 (
        echo     [OK] Qt6 CMake integration is available
    ) else (
        echo     [!] Qt6 CMake integration may need CMAKE_PREFIX_PATH
        echo         Set: set CMAKE_PREFIX_PATH=C:\Qt\6.*\mingw_64
    )
)

echo.
echo ========================================
if %ALL_OK% equ 1 (
    if %COMPILER_OK% equ 1 (
        echo   [SUCCESS] All dependencies are installed!
        echo   You can now run start.bat to launch the game
    ) else (
        echo   [PARTIAL] CMake and Qt6 are OK, but no compiler found
        echo   Please install Visual Studio or MinGW
    )
) else (
    echo   [INFO] Some dependencies are missing
    echo   Please run install_env.bat to install automatically
    echo   Or refer to WINDOWS_SETUP_GUIDE.md for manual installation
)
echo ========================================
echo.
echo Quick Links:
echo   - Auto Install: install_env.bat
echo   - Visual Studio: https://visualstudio.microsoft.com/downloads/
echo   - CMake: https://cmake.org/download/
echo   - Qt6: https://www.qt.io/download-qt-installer
echo.
echo After installing, restart your terminal and run check_env.bat again
echo.
pause
