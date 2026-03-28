@echo off
REM Plane War 游戏 Windows 一键启动脚本
REM 支持 Visual Studio 2019/2022 和 MinGW
REM
REM 使用方法: 双击运行或在命令行执行 start.bat

setlocal enabledelayedexpansion

REM 颜色设置 (需要 Windows 10+)
set "GREEN=[92m"
set "RED=[91m"
set "YELLOW=[93m"
set "CYAN=[96m"
set "PURPLE=[95m"
set "NC=[0m"

REM 路径配置
set "SCRIPT_DIR=%~dp0"
set "PROJECT_ROOT=%SCRIPT_DIR%.."
set "GAME_DIR=%PROJECT_ROOT%\game"
set "BUILD_DIR=%GAME_DIR%\build"

REM 打印横幅
echo.
echo %PURPLE%╔══════════════════════════════════════════════════════════════╗%NC%
echo %PURPLE%║                                                              ║%NC%
echo %PURPLE%║       ✈️  飞机大战 (Plane War) - Windows 启动脚本  ✈️        ║%NC%
echo %PURPLE%║                                                              ║%NC%
echo %PURPLE%╚══════════════════════════════════════════════════════════════╝%NC%
echo.

REM 检查 CMake
echo %CYAN%[CHECK]%NC% 检查 CMake...
where cmake >nul 2>&1
if %errorlevel% neq 0 (
    echo %RED%[ERROR]%NC% CMake 未找到!
    echo.
    echo 请安装 CMake:
    echo   1. 访问 https://cmake.org/download/
    echo   2. 下载并安装 CMake
    echo   3. 确保添加到 PATH
    echo.
    pause
    exit /b 1
)
echo %GREEN%[OK]%NC% CMake 已安装

REM 检查 Qt
echo %CYAN%[CHECK]%NC% 检查 Qt...
set "QT_FOUND=0"
set "QT_PATH="

REM 检查常见 Qt 安装路径
for %%d in (
    "C:\Qt\6.5.0\msvc2019_64"
    "C:\Qt\6.5.0\mingw_64"
    "C:\Qt\6.4.0\msvc2019_64"
    "C:\Qt\6.4.0\mingw_64"
    "C:\Qt\6.6.0\msvc2019_64"
    "C:\Qt\6.6.0\mingw_64"
    "%USERPROFILE%\Qt\6.5.0\msvc2019_64"
    "%USERPROFILE%\Qt\6.5.0\mingw_64"
) do (
    if exist "%%~d\bin\qmake.exe" (
        set "QT_PATH=%%~d"
        set "QT_FOUND=1"
        goto :qt_found
    )
)

:qt_found
if %QT_FOUND% equ 0 (
    echo %RED%[ERROR]%NC% Qt 未找到!
    echo.
    echo 请安装 Qt:
    echo   1. 访问 https://www.qt.io/download-qt-installer
    echo   2. 下载 Qt Online Installer
    echo   3. 安装 Qt 6.x 和对应的编译器套件
    echo.
    pause
    exit /b 1
)
echo %GREEN%[OK]%NC% Qt 已安装: %QT_PATH%

REM 检查编译器
echo %CYAN%[CHECK]%NC% 检查编译器...
set "COMPILER_FOUND=0"
set "GENERATOR="

REM 检查 Visual Studio
where cl >nul 2>&1
if %errorlevel% equ 0 (
    set "COMPILER_FOUND=1"
    set "GENERATOR=Visual Studio 17 2022"
    echo %GREEN%[OK]%NC% Visual Studio 编译器已找到
    goto :compiler_found
)

REM 检查 MinGW
where g++ >nul 2>&1
if %errorlevel% equ 0 (
    set "COMPILER_FOUND=1"
    set "GENERATOR=MinGW Makefiles"
    echo %GREEN%[OK]%NC% MinGW 编译器已找到
    goto :compiler_found
)

:compiler_found
if %COMPILER_FOUND% equ 0 (
    echo %RED%[ERROR]%NC% 未找到 C++ 编译器!
    echo.
    echo 请安装以下任一编译器:
    echo   1. Visual Studio 2019/2022 (推荐)
    echo   2. MinGW-w64
    echo.
    pause
    exit /b 1
)

REM 构建游戏
echo.
echo %CYAN%[BUILD]%NC% 构建游戏...

if not exist "%BUILD_DIR%" mkdir "%BUILD_DIR%"
cd /d "%BUILD_DIR%"

echo %CYAN%[BUILD]%NC% 运行 CMake...
cmake .. -DCMAKE_PREFIX_PATH="%QT_PATH%" -DCMAKE_BUILD_TYPE=Release
if %errorlevel% neq 0 (
    echo %RED%[ERROR]%NC% CMake 配置失败!
    pause
    exit /b 1
)

echo %CYAN%[BUILD]%NC% 编译中...
cmake --build . --config Release --parallel
if %errorlevel% neq 0 (
    echo %RED%[ERROR]%NC% 编译失败!
    pause
    exit /b 1
)

echo %GREEN%[OK]%NC% 构建成功!

REM 复制 Qt DLL
echo %CYAN%[DEPLOY]%NC% 复制运行时库...
set "EXE_DIR=%BUILD_DIR%\bin\Release"
if not exist "%EXE_DIR%" set "EXE_DIR=%BUILD_DIR%\bin"

if exist "%QT_PATH%\bin\windeployqt.exe" (
    "%QT_PATH%\bin\windeployqt.exe" "%EXE_DIR%\PlaneWar.exe" --no-translations
)

REM 运行游戏
echo.
echo %GREEN%════════════════════════════════════════════════════════════════%NC%
echo %GREEN%  构建完成! 启动游戏...%NC%
echo %GREEN%════════════════════════════════════════════════════════════════%NC%
echo.
echo   操作说明:
echo   移动: WASD / 方向键
echo   射击: 空格
echo   炸弹: B
echo   暂停: ESC / P
echo.

cd /d "%EXE_DIR%"
start "" PlaneWar.exe

endlocal
