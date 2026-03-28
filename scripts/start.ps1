# Plane War 游戏 Windows PowerShell 一键启动脚本
# 支持 Visual Studio 2019/2022 和 MinGW
#
# 使用方法: 
#   Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
#   .\start.ps1

$ErrorActionPreference = "Stop"

# 路径配置
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptDir
$GameDir = Join-Path $ProjectRoot "game"
$BuildDir = Join-Path $GameDir "build"

# 辅助函数
function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    Write-Host $Message -ForegroundColor $Color
}

function Write-Info {
    param([string]$Message)
    Write-Host "[INFO] " -ForegroundColor Green -NoNewline
    Write-Host $Message
}

function Write-Error {
    param([string]$Message)
    Write-Host "[ERROR] " -ForegroundColor Red -NoNewline
    Write-Host $Message
}

function Write-Step {
    param([string]$Message)
    Write-Host "[STEP] " -ForegroundColor Cyan -NoNewline
    Write-Host $Message
}

# 打印横幅
function Show-Banner {
    Clear-Host
    Write-Host ""
    Write-Host "╔══════════════════════════════════════════════════════════════╗" -ForegroundColor Magenta
    Write-Host "║                                                              ║" -ForegroundColor Magenta
    Write-Host "║       ✈️  飞机大战 (Plane War) - Windows 启动脚本  ✈️        ║" -ForegroundColor Magenta
    Write-Host "║                                                              ║" -ForegroundColor Magenta
    Write-Host "║           PowerShell 版本 - 支持 VS2019/2022                 ║" -ForegroundColor Magenta
    Write-Host "║                                                              ║" -ForegroundColor Magenta
    Write-Host "╚══════════════════════════════════════════════════════════════╝" -ForegroundColor Magenta
    Write-Host ""
}

# 查找 Qt 安装路径
function Find-QtPath {
    $QtPaths = @(
        "C:\Qt\6.5.0\msvc2019_64",
        "C:\Qt\6.5.0\msvc2022_64",
        "C:\Qt\6.5.0\mingw_64",
        "C:\Qt\6.6.0\msvc2019_64",
        "C:\Qt\6.6.0\msvc2022_64",
        "C:\Qt\6.4.0\msvc2019_64",
        "$env:USERPROFILE\Qt\6.5.0\msvc2019_64",
        "$env:USERPROFILE\Qt\6.5.0\msvc2022_64",
        "$env:USERPROFILE\Qt\6.5.0\mingw_64"
    )
    
    foreach ($path in $QtPaths) {
        if (Test-Path "$path\bin\qmake.exe") {
            return $path
        }
    }
    
    return $null
}

# 查找 Visual Studio
function Find-VisualStudio {
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    
    if (Test-Path $vswhere) {
        $vsPath = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
        if ($vsPath) {
            return $vsPath
        }
    }
    
    return $null
}

# 主函数
function Main {
    Show-Banner
    
    # 检查 CMake
    Write-Step "检查 CMake..."
    $cmake = Get-Command cmake -ErrorAction SilentlyContinue
    if (-not $cmake) {
        Write-Error "CMake 未安装!"
        Write-Host ""
        Write-Host "请安装 CMake:"
        Write-Host "  1. 访问 https://cmake.org/download/"
        Write-Host "  2. 下载并安装 CMake"
        Write-Host "  3. 确保添加到 PATH"
        Read-Host "按回车键退出"
        exit 1
    }
    Write-Info "CMake 已安装: $($cmake.Source)"
    
    # 检查 Qt
    Write-Step "检查 Qt..."
    $QtPath = Find-QtPath
    if (-not $QtPath) {
        Write-Error "Qt 未找到!"
        Write-Host ""
        Write-Host "请安装 Qt:"
        Write-Host "  1. 访问 https://www.qt.io/download-qt-installer"
        Write-Host "  2. 下载 Qt Online Installer"
        Write-Host "  3. 安装 Qt 6.x 和对应的编译器套件"
        Read-Host "按回车键退出"
        exit 1
    }
    Write-Info "Qt 已安装: $QtPath"
    
    # 检查 Visual Studio
    Write-Step "检查 Visual Studio..."
    $VsPath = Find-VisualStudio
    $Generator = ""
    
    if ($VsPath) {
        Write-Info "Visual Studio 已安装: $VsPath"
        $Generator = "Visual Studio 17 2022"
        
        # 设置 VS 环境
        $vcvarsall = Join-Path $VsPath "VC\Auxiliary\Build\vcvars64.bat"
        if (Test-Path $vcvarsall) {
            Write-Info "加载 Visual Studio 环境..."
            cmd /c "`"$vcvarsall`" && set" | ForEach-Object {
                if ($_ -match "^([^=]+)=(.*)$") {
                    [System.Environment]::SetEnvironmentVariable($matches[1], $matches[2], "Process")
                }
            }
        }
    } else {
        Write-Error "Visual Studio 未找到!"
        Write-Host ""
        Write-Host "请安装 Visual Studio 2019 或 2022"
        Read-Host "按回车键退出"
        exit 1
    }
    
    # 构建游戏
    Write-Host ""
    Write-Step "构建游戏..."
    
    if (-not (Test-Path $BuildDir)) {
        New-Item -ItemType Directory -Path $BuildDir -Force | Out-Null
    }
    
    Set-Location $BuildDir
    
    Write-Step "运行 CMake..."
    & cmake .. -G $Generator -A x64 "-DCMAKE_PREFIX_PATH=$QtPath" -DCMAKE_BUILD_TYPE=Release
    if ($LASTEXITCODE -ne 0) {
        Write-Error "CMake 配置失败!"
        Read-Host "按回车键退出"
        exit 1
    }
    
    Write-Step "编译中..."
    & cmake --build . --config Release --parallel
    if ($LASTEXITCODE -ne 0) {
        Write-Error "编译失败!"
        Read-Host "按回车键退出"
        exit 1
    }
    
    Write-Info "构建成功!"
    
    # 部署 Qt DLL
    Write-Step "部署运行时库..."
    $ExeDir = Join-Path $BuildDir "bin\Release"
    if (-not (Test-Path $ExeDir)) {
        $ExeDir = Join-Path $BuildDir "bin"
    }
    
    $windeployqt = Join-Path $QtPath "bin\windeployqt.exe"
    if (Test-Path $windeployqt) {
        & $windeployqt "$ExeDir\PlaneWar.exe" --no-translations
    }
    
    # 运行游戏
    Write-Host ""
    Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Green
    Write-Host "  构建完成! 启动游戏..." -ForegroundColor Green
    Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Green
    Write-Host ""
    Write-Host "  操作说明:"
    Write-Host "  移动: WASD / 方向键"
    Write-Host "  射击: 空格"
    Write-Host "  炸弹: B"
    Write-Host "  暂停: ESC / P"
    Write-Host ""
    
    Set-Location $ExeDir
    Start-Process ".\PlaneWar.exe"
}

# 运行主函数
Main
