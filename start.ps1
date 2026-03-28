#Requires -Version 5.1
<#
.SYNOPSIS
    飞机大战 (Plane War) - Windows PowerShell 傻瓜式一键启动脚本

.DESCRIPTION
    自动检测环境、安装依赖、构建并运行游戏
    支持 Visual Studio 2019/2022

.EXAMPLE
    .\start.ps1
#>

$ErrorActionPreference = "Continue"
$Host.UI.RawUI.WindowTitle = "飞机大战 - Plane War"

# ═══════════════════════════════════════════════════════════════
# 配置
# ═══════════════════════════════════════════════════════════════
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = $ScriptDir
$GameDir = Join-Path $ProjectRoot "game"
$BuildDir = Join-Path $GameDir "build"
$QtPath = $null

# ═══════════════════════════════════════════════════════════════
# 辅助函数
# ═══════════════════════════════════════════════════════════════
function Write-Info { param([string]$Msg) Write-Host "[√] " -ForegroundColor Green -NoNewline; Write-Host $Msg }
function Write-Warn { param([string]$Msg) Write-Host "[!] " -ForegroundColor Yellow -NoNewline; Write-Host $Msg }
function Write-Err { param([string]$Msg) Write-Host "[×] " -ForegroundColor Red -NoNewline; Write-Host $Msg }
function Write-Step { param([string]$Msg) Write-Host "[➤] " -ForegroundColor Cyan -NoNewline; Write-Host $Msg }

function Show-Banner {
    Clear-Host
    Write-Host ""
    Write-Host "    ╔═══════════════════════════════════════════════════════════════════╗" -ForegroundColor Magenta
    Write-Host "    ║                                                                   ║" -ForegroundColor Magenta
    Write-Host "    ║      ██████╗ ██╗      █████╗ ███╗   ██╗███████╗                   ║" -ForegroundColor Magenta
    Write-Host "    ║      ██╔══██╗██║     ██╔══██╗████╗  ██║██╔════╝                   ║" -ForegroundColor Magenta
    Write-Host "    ║      ██████╔╝██║     ███████║██╔██╗ ██║█████╗                     ║" -ForegroundColor Magenta
    Write-Host "    ║      ██╔═══╝ ██║     ██╔══██║██║╚██╗██║██╔══╝                     ║" -ForegroundColor Magenta
    Write-Host "    ║      ██║     ███████╗██║  ██║██║ ╚████║███████╗                   ║" -ForegroundColor Magenta
    Write-Host "    ║      ╚═╝     ╚══════╝╚═╝  ╚═╝╚═╝  ╚═══╝╚══════╝                   ║" -ForegroundColor Magenta
    Write-Host "    ║                                                                   ║" -ForegroundColor Magenta
    Write-Host "    ║      ██╗    ██╗ █████╗ ██████╗                                    ║" -ForegroundColor Magenta
    Write-Host "    ║      ██║    ██║██╔══██╗██╔══██╗                                   ║" -ForegroundColor Magenta
    Write-Host "    ║      ██║ █╗ ██║███████║██████╔╝                                   ║" -ForegroundColor Magenta
    Write-Host "    ║      ██║███╗██║██╔══██║██╔══██╗                                   ║" -ForegroundColor Magenta
    Write-Host "    ║      ╚███╔███╔╝██║  ██║██║  ██║                                   ║" -ForegroundColor Magenta
    Write-Host "    ║       ╚══╝╚══╝ ╚═╝  ╚═╝╚═╝  ╚═╝                                   ║" -ForegroundColor Magenta
    Write-Host "    ║                                                                   ║" -ForegroundColor Magenta
    Write-Host "    ║                飞机大战 - Windows PowerShell 启动                 ║" -ForegroundColor Magenta
    Write-Host "    ║                                                                   ║" -ForegroundColor Magenta
    Write-Host "    ╚═══════════════════════════════════════════════════════════════════╝" -ForegroundColor Magenta
    Write-Host ""
}

function Find-QtPath {
    $QtPaths = @(
        "C:\Qt\6.8.0\msvc2022_64",
        "C:\Qt\6.7.0\msvc2022_64",
        "C:\Qt\6.6.0\msvc2022_64",
        "C:\Qt\6.5.0\msvc2022_64",
        "C:\Qt\6.8.0\msvc2019_64",
        "C:\Qt\6.7.0\msvc2019_64",
        "C:\Qt\6.6.0\msvc2019_64",
        "C:\Qt\6.5.0\msvc2019_64",
        "C:\Qt\6.5.0\mingw_64",
        "$env:USERPROFILE\Qt\6.8.0\msvc2022_64",
        "$env:USERPROFILE\Qt\6.7.0\msvc2022_64",
        "$env:USERPROFILE\Qt\6.6.0\msvc2022_64",
        "$env:USERPROFILE\Qt\6.5.0\msvc2022_64"
    )
    
    foreach ($path in $QtPaths) {
        $expandedPath = [Environment]::ExpandEnvironmentVariables($path)
        if (Test-Path "$expandedPath\bin\qmake.exe") {
            return $expandedPath
        }
    }
    return $null
}

function Find-VisualStudio {
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    if (Test-Path $vswhere) {
        $vsPath = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
        return $vsPath
    }
    return $null
}

function Install-WithWinget {
    param([string]$PackageId, [string]$Name)
    
    Write-Step "安装 $Name..."
    try {
        winget install $PackageId --silent --accept-package-agreements --accept-source-agreements
        return $true
    } catch {
        Write-Err "安装 $Name 失败"
        return $false
    }
}

# ═══════════════════════════════════════════════════════════════
# 主程序
# ═══════════════════════════════════════════════════════════════
function Main {
    Show-Banner
    
    $needInstall = @()
    
    # ─────────────────────────────────────────────────────────────
    # Step 1: 检查依赖
    # ─────────────────────────────────────────────────────────────
    Write-Host "[1/4] 检测系统环境..." -ForegroundColor Cyan
    Write-Host ""
    
    # 检查 CMake
    Write-Host "    检查 CMake..." -NoNewline
    $cmake = Get-Command cmake -ErrorAction SilentlyContinue
    if ($cmake) {
        $cmakeVer = (cmake --version | Select-Object -First 1) -replace "cmake version ", ""
        Write-Host " [√] $cmakeVer" -ForegroundColor Green
    } else {
        Write-Host " [!] 未安装" -ForegroundColor Yellow
        $needInstall += "cmake"
    }
    
    # 检查 Visual Studio
    Write-Host "    检查 Visual Studio..." -NoNewline
    $vsPath = Find-VisualStudio
    if ($vsPath) {
        Write-Host " [√] 已安装" -ForegroundColor Green
    } else {
        Write-Host " [!] 未安装" -ForegroundColor Yellow
        $needInstall += "vs"
    }
    
    # 检查 Qt
    Write-Host "    检查 Qt6..." -NoNewline
    $QtPath = Find-QtPath
    if ($QtPath) {
        Write-Host " [√] $QtPath" -ForegroundColor Green
    } else {
        Write-Host " [!] 未安装" -ForegroundColor Yellow
        $needInstall += "qt"
    }
    
    Write-Host ""
    
    # ─────────────────────────────────────────────────────────────
    # Step 2: 安装缺失依赖
    # ─────────────────────────────────────────────────────────────
    if ($needInstall.Count -gt 0) {
        Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor White
        Write-Host "  需要安装以下依赖:" -ForegroundColor White
        Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor White
        Write-Host ""
        
        if ($needInstall -contains "cmake") { Write-Host "    • CMake (构建工具)" }
        if ($needInstall -contains "vs") { Write-Host "    • Visual Studio Build Tools (C++ 编译器)" }
        if ($needInstall -contains "qt") { Write-Host "    • Qt6 (图形界面框架)" }
        Write-Host ""
        
        # 检查 winget
        $hasWinget = Get-Command winget -ErrorAction SilentlyContinue
        
        if ($hasWinget) {
            $response = Read-Host "检测到 winget，是否自动安装? [Y/n]"
            if ([string]::IsNullOrEmpty($response)) { $response = "Y" }
            
            if ($response -match "^[Yy]") {
                Write-Host ""
                
                if ($needInstall -contains "cmake") {
                    Install-WithWinget "Kitware.CMake" "CMake"
                }
                
                if ($needInstall -contains "vs") {
                    Write-Step "安装 Visual Studio Build Tools..."
                    winget install Microsoft.VisualStudio.2022.BuildTools --silent --accept-package-agreements --accept-source-agreements --override "--add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
                    Write-Host ""
                    Write-Warn "Visual Studio Build Tools 已安装"
                    Write-Warn "请重新打开 PowerShell 后再运行此脚本"
                    Read-Host "按回车键退出"
                    exit
                }
                
                if ($needInstall -contains "qt") {
                    Write-Host ""
                    Write-Warn "Qt6 需要手动安装"
                    Write-Host ""
                    Write-Host "  1. 访问: https://www.qt.io/download-qt-installer"
                    Write-Host "  2. 下载 Qt Online Installer"
                    Write-Host "  3. 安装时选择:"
                    Write-Host "     - Qt 6.5 或更高版本"
                    Write-Host "     - MSVC 2019/2022 64-bit 组件"
                    Write-Host "  4. 安装完成后重新运行此脚本"
                    Write-Host ""
                    Start-Process "https://www.qt.io/download-qt-installer"
                    Read-Host "按回车键退出"
                    exit
                }
            } else {
                Show-ManualInstall $needInstall
                exit
            }
        } else {
            Show-ManualInstall $needInstall
            exit
        }
    }
    
    # ─────────────────────────────────────────────────────────────
    # Step 3: 构建游戏
    # ─────────────────────────────────────────────────────────────
    Write-Host ""
    Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor White
    Write-Host "  构建游戏" -ForegroundColor White
    Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor White
    Write-Host ""
    
    # 重新查找 Qt
    if (-not $QtPath) {
        $QtPath = Find-QtPath
    }
    
    if (-not $QtPath) {
        Write-Err "Qt 未找到，无法构建"
        Read-Host "按回车键退出"
        exit 1
    }
    
    # 检查是否已构建
    $ExePath = Join-Path $BuildDir "bin\Release\PlaneWar.exe"
    if (-not (Test-Path $ExePath)) {
        $ExePath = Join-Path $BuildDir "bin\PlaneWar.exe"
    }
    
    if (Test-Path $ExePath) {
        Write-Info "游戏已构建，跳过"
    } else {
        # 创建构建目录
        if (-not (Test-Path $BuildDir)) {
            New-Item -ItemType Directory -Path $BuildDir -Force | Out-Null
        }
        
        Set-Location $BuildDir
        
        # 设置 VS 环境
        if ($vsPath) {
            $vcvarsall = Join-Path $vsPath "VC\Auxiliary\Build\vcvars64.bat"
            if (Test-Path $vcvarsall) {
                Write-Step "加载 Visual Studio 环境..."
                cmd /c "`"$vcvarsall`" && set" | ForEach-Object {
                    if ($_ -match "^([^=]+)=(.*)$") {
                        [System.Environment]::SetEnvironmentVariable($matches[1], $matches[2], "Process")
                    }
                }
            }
        }
        
        Write-Host "[2/4] 配置 CMake..." -ForegroundColor Cyan
        $cmakeResult = cmake .. -G "Visual Studio 17 2022" -A x64 "-DCMAKE_PREFIX_PATH=$QtPath" -DCMAKE_BUILD_TYPE=Release 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Err "CMake 配置失败"
            Write-Host $cmakeResult
            Read-Host "按回车键退出"
            exit 1
        }
        
        Write-Host ""
        Write-Host "[3/4] 编译中 (这可能需要几分钟)..." -ForegroundColor Cyan
        cmake --build . --config Release --parallel
        if ($LASTEXITCODE -ne 0) {
            Write-Err "编译失败"
            Read-Host "按回车键退出"
            exit 1
        }
        
        Write-Info "构建成功!"
        
        # 部署 Qt DLL
        Write-Host ""
        Write-Host "[4/4] 部署运行时库..." -ForegroundColor Cyan
        $ExeDir = Join-Path $BuildDir "bin\Release"
        if (-not (Test-Path $ExeDir)) {
            $ExeDir = Join-Path $BuildDir "bin"
        }
        
        $windeployqt = Join-Path $QtPath "bin\windeployqt.exe"
        if (Test-Path $windeployqt) {
            & $windeployqt "$ExeDir\PlaneWar.exe" --no-translations 2>$null
            Write-Info "Qt 运行库已部署"
        }
        
        $ExePath = Join-Path $ExeDir "PlaneWar.exe"
    }
    
    # ─────────────────────────────────────────────────────────────
    # Step 4: 运行游戏
    # ─────────────────────────────────────────────────────────────
    Write-Host ""
    Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor White
    Write-Host "  启动游戏" -ForegroundColor White
    Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor White
    Write-Host ""
    Write-Host "  游戏操作说明:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "    移动     方向键 / WASD" -ForegroundColor Green
    Write-Host "    射击     空格键" -ForegroundColor Green
    Write-Host "    炸弹     B 键" -ForegroundColor Green
    Write-Host "    暂停     ESC / P 键" -ForegroundColor Green
    Write-Host ""
    Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host ""
    
    if (Test-Path $ExePath) {
        Write-Info "正在启动游戏..."
        Start-Process $ExePath
        Write-Info "游戏已启动!"
    } else {
        Write-Err "找不到游戏可执行文件: $ExePath"
        Read-Host "按回车键退出"
        exit 1
    }
}

function Show-ManualInstall {
    param([array]$Items)
    
    Write-Host ""
    Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor White
    Write-Host "  请手动安装以下依赖:" -ForegroundColor White
    Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor White
    Write-Host ""
    
    if ($Items -contains "cmake") {
        Write-Host "  CMake:" -ForegroundColor Cyan
        Write-Host "    下载: https://cmake.org/download/"
        Write-Host "    安装时勾选 'Add CMake to PATH'"
        Write-Host ""
    }
    
    if ($Items -contains "vs") {
        Write-Host "  Visual Studio 2022:" -ForegroundColor Cyan
        Write-Host "    下载: https://visualstudio.microsoft.com/downloads/"
        Write-Host "    安装 'Desktop development with C++' 工作负载"
        Write-Host ""
    }
    
    if ($Items -contains "qt") {
        Write-Host "  Qt6:" -ForegroundColor Cyan
        Write-Host "    下载: https://www.qt.io/download-qt-installer"
        Write-Host "    安装 Qt 6.5+ 和 MSVC 2019/2022 64-bit 组件"
        Write-Host ""
    }
    
    Write-Host "  安装完成后，请重新运行此脚本"
    Write-Host ""
    Read-Host "按回车键退出"
}

# 运行主程序
Main
