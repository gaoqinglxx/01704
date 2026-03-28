@echo off
setlocal enabledelayedexpansion

REM 设置UTF-8编码
chcp 65001 >nul

REM ==============================================================
REM  飞机大战 (Plane War) - Windows 傻瓜式一键启动脚本
REM  自动检测环境、安装依赖、构建并运行游戏
REM  
REM  使用方法: 双击运行 start.bat
REM ==============================================================

REM 颜色设置 - 简化版，适配更多终端环境
set "GREEN="
set "RED="
set "YELLOW="
set "CYAN="
set "PURPLE="
set "WHITE="
set "NC="

REM 尝试启用ANSI颜色支持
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
    REM 如果ANSI颜色不支持，使用空字符串避免命令解析错误
    set "GREEN="
    set "RED="
    set "YELLOW="
    set "CYAN="
    set "PURPLE="
    set "WHITE="
    set "NC="
)

REM 路径配置
set "SCRIPT_DIR=%~dp0"
set "PROJECT_ROOT=%SCRIPT_DIR%"
set "GAME_DIR=%PROJECT_ROOT%game"
set "BUILD_DIR=%GAME_DIR%\build"
set "QT_PATH="
set "NEED_INSTALL=0"

REM 打印横幅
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
echo %PURPLE%    |                  飞机大战 - Windows 一键启动                      |%NC%
echo %PURPLE%    |                                                                   |%NC%
echo %PURPLE%    +===================================================================+%NC%
echo.

REM ==============================================================
REM  检查系统环境
REM ==============================================================
echo %CYAN%[1/4]%NC% 检测系统环境...
echo.

REM 检查 CMake
echo     检查 CMake...
where cmake >nul 2>&1
if %errorlevel% neq 0 (
    echo     %YELLOW%[!] CMake 未安装%NC%
    set "NEED_INSTALL=1"
    set "NEED_CMAKE=1"
) else (
    for /f "tokens=3" %%v in ('cmake --version ^| findstr /i "version"') do (
        echo     %GREEN%[√] CMake: %%v%NC%
    )
)

REM 检查编译器
echo     检查 C++ 编译器...
set "HAS_COMPILER=0"
where cl >nul 2>&1
if %errorlevel% equ 0 (
    echo     %GREEN%[√] Visual Studio 编译器已安装%NC%
    set "HAS_COMPILER=1"
    set "USE_VS=1"
) else (
    where g++ >nul 2>&1
    if %errorlevel% equ 0 (
        echo     %GREEN%[√] MinGW G++ 已安装%NC%
        set "HAS_COMPILER=1"
        set "USE_MINGW=1"
    ) else (
        echo     %YELLOW%[!] C++ 编译器未安装%NC%
        set "NEED_INSTALL=1"
        set "NEED_COMPILER=1"
    )
)

REM 检查 Qt
echo     检查 Qt6...
call :find_qt
if "%QT_PATH%"=="" (
    echo     %YELLOW%[!] Qt6 未安装%NC%
    set "NEED_INSTALL=1"
    set "NEED_QT=1"
) else (
    echo     %GREEN%[√] Qt6: %QT_PATH%%NC%
)

echo.

REM ==============================================================
REM  安装缺失的依赖
REM ==============================================================
if %NEED_INSTALL% equ 1 (
    echo %WHITE%=================================================================%NC%
echo %WHITE%  需要安装以下依赖:%NC%
echo %WHITE%=================================================================%NC%
    echo.
    if defined NEED_CMAKE echo     - CMake (构建工具^)
    if defined NEED_COMPILER echo     - Visual Studio Build Tools (C++ 编译器^)
    if defined NEED_QT echo     - Qt6 (图形界面框架^)
    echo.
    
    REM 检查 winget
    :: 使用PowerShell检查winget是否可用，因为winget是PowerShell命令
    powershell -Command "Get-Command winget -ErrorAction SilentlyContinue" >nul 2>&1
    if %errorlevel% equ 0 (
        echo %CYAN%检测到 winget，可以自动安装依赖%NC%
        echo.
        
        REM 检查是否为非交互式环境（如脚本调用）
        set "INSTALL_CHOICE=Y"
        echo %CMDCMDLINE% | findstr /i /c:" /c " >nul 2>&1
        if %errorlevel% neq 0 (
            REM 交互式环境，询问用户
            set /p "INSTALL_CHOICE=是否自动安装? [Y/n]: "
            if /i "!INSTALL_CHOICE!"=="" set "INSTALL_CHOICE=Y"
        ) else (
            REM 非交互式环境，自动安装
            echo %CYAN%非交互式环境检测到，自动执行安装...%NC%
        )
        
        if /i "!INSTALL_CHOICE!"=="Y" (
            call :install_deps_winget
        ) else (
            call :show_manual_install
            pause
            exit /b 1
        )
    ) else (
        echo %YELLOW%未检测到 winget，请手动安装依赖%NC%
        call :show_manual_install
        pause
        exit /b 1
    )
)

REM ==============================================================
REM  构建游戏
REM ==============================================================
echo.
echo %WHITE%=================================================================%NC%
echo %WHITE%  构建游戏%NC%
echo %WHITE%=================================================================%NC%
echo.

REM 重新检测 Qt (可能刚安装)
if "%QT_PATH%"=="" call :find_qt
if "%QT_PATH%"=="" (
    echo %RED%[错误] Qt 未找到，无法构建%NC%
    pause
    exit /b 1
)

REM 检查是否已构建
set "EXE_PATH=%BUILD_DIR%\bin\Release\PlaneWar.exe"
if not exist "%EXE_PATH%" set "EXE_PATH=%BUILD_DIR%\bin\PlaneWar.exe"

if exist "%EXE_PATH%" (
    echo %GREEN%[√] 游戏已构建，跳过%NC%
    goto :run_game
)

REM 创建构建目录
if not exist "%BUILD_DIR%" mkdir "%BUILD_DIR%"
cd /d "%BUILD_DIR%"

REM 确定生成器
set "GENERATOR="
if defined USE_VS (
    set "GENERATOR=Visual Studio 17 2022"
) else if defined USE_MINGW (
    set "GENERATOR=MinGW Makefiles"
) else (
    REM 默认尝试 VS
    set "GENERATOR=Visual Studio 17 2022"
)

echo %CYAN%[2/4]%NC% 配置 CMake...
cmake .. -G "%GENERATOR%" -A x64 -DCMAKE_PREFIX_PATH="%QT_PATH%" -DCMAKE_BUILD_TYPE=Release
if %errorlevel% neq 0 (
    echo %RED%[错误] CMake 配置失败%NC%
    pause
    exit /b 1
)

echo.
echo %CYAN%[3/4]%NC% 编译中 (这可能需要几分钟)...
cmake --build . --config Release --parallel
if %errorlevel% neq 0 (
    echo %RED%[错误] 编译失败%NC%
    pause
    exit /b 1
)

echo %GREEN%[√] 构建成功!%NC%

REM 部署 Qt DLL
echo.
echo %CYAN%[4/4]%NC% 部署运行时库...
set "EXE_DIR=%BUILD_DIR%\bin\Release"
if not exist "%EXE_DIR%" set "EXE_DIR=%BUILD_DIR%\bin"

if exist "%QT_PATH%\bin\windeployqt.exe" (
    "%QT_PATH%\bin\windeployqt.exe" "%EXE_DIR%\PlaneWar.exe" --no-translations >nul 2>&1
    echo %GREEN%[√] Qt 运行库已部署%NC%
)

REM ==============================================================
REM  启动游戏
REM ==============================================================
:run_game
echo.
echo %WHITE%=================================================================%NC%
echo %WHITE%  启动游戏%NC%
echo %WHITE%=================================================================%NC%
echo.
echo   %CYAN%游戏操作说明:%NC%
echo.
echo     %GREEN%移动%NC%     方向键 / WASD
echo     %GREEN%射击%NC%     空格键
echo     %GREEN%炸弹%NC%     B 键
echo     %GREEN%暂停%NC%     ESC / P 键
echo.
echo %WHITE%════════════════════════════════════════════════════════════════%NC%
echo.

set "EXE_PATH=%BUILD_DIR%\bin\Release\PlaneWar.exe"
if not exist "%EXE_PATH%" set "EXE_PATH=%BUILD_DIR%\bin\PlaneWar.exe"

if exist "%EXE_PATH%" (
    echo %GREEN%[√] 正在启动游戏...%NC%
    start "" "%EXE_PATH%"
    echo %GREEN%[√] 游戏已启动!%NC%
) else (
    echo %RED%[错误] 找不到游戏可执行文件%NC%
    pause
    exit /b 1
)

echo.
echo 按任意键退出...
pause >nul
exit /b 0

REM ==============================================================
REM  函数: 查找 Qt 安装路径
REM ==============================================================
:find_qt
set "QT_PATH="

REM 首先尝试从环境变量或PATH查找qmake
where qmake >nul 2>&1
if %errorlevel% equ 0 (
    for /f "delims=" %%a in ('where qmake') do (
        set "QT_BIN=%%~dpa"
        set "QT_PATH=!QT_BIN:~0,-4!"
        goto :eof
    )
)

REM 尝试从Qt默认安装路径查找（支持更多版本）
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

REM 尝试查找Program Files中的Qt安装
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
REM  函数: 使用 winget 安装依赖
REM ==============================================================
:install_deps_winget
echo.
echo %CYAN%正在安装依赖...%NC%
echo.

if defined NEED_CMAKE (
    echo 安装 CMake...
    winget install Kitware.CMake --silent --accept-package-agreements --accept-source-agreements
)

if defined NEED_COMPILER (
    echo 安装 Visual Studio Build Tools...
    winget install Microsoft.VisualStudio.2022.BuildTools --silent --accept-package-agreements --accept-source-agreements --override "--add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
    echo.
    echo %YELLOW%[!] Visual Studio Build Tools 已安装%NC%
    echo %YELLOW%    请重新打开命令提示符或重启电脑后再运行此脚本%NC%
    pause
    exit /b 0
)

if defined NEED_QT (
    echo.
    echo %YELLOW%[!] Qt6 需要手动安装%NC%
    echo.
    echo     1. 访问: https://www.qt.io/download-qt-installer
    echo     2. 下载 Qt Online Installer
    echo     3. 安装时选择:
    echo        - Qt 6.5 或更高版本
    echo        - MSVC 2019/2022 64-bit 组件
    echo     4. 安装完成后重新运行此脚本
    echo.
    start "" "https://www.qt.io/download-qt-installer"
    pause
    exit /b 0
)

echo %GREEN%[√] 依赖安装完成!%NC%
goto :eof

REM ==============================================================
REM  函数: 显示手动安装说明
REM ==============================================================
:show_manual_install
echo.
echo %WHITE%=================================================================%NC%
echo %WHITE%  请手动安装以下依赖:%NC%
echo %WHITE%=================================================================%NC%
echo.

if defined NEED_CMAKE (
    echo   %CYAN%CMake:%NC%
    echo     下载: https://cmake.org/download/
    echo     安装时勾选 "Add CMake to PATH"
    echo.
)

if defined NEED_COMPILER (
    echo   %CYAN%Visual Studio 2022:%NC%
    echo     下载: https://visualstudio.microsoft.com/downloads/
    echo     安装 "Desktop development with C++" 工作负载
    echo.
)

if defined NEED_QT (
    echo   %CYAN%Qt6:%NC%
    echo     下载: https://www.qt.io/download-qt-installer
    echo     安装 Qt 6.5+ 和 MSVC 2019/2022 64-bit 组件
    echo.
)

echo   安装完成后，请重新运行此脚本
echo.
goto :eof
