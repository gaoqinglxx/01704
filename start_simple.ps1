# 飞机大战 (Plane War) - 简化版启动脚本
# 使用方法: 右键 -> 使用PowerShell运行

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  飞机大战 - Windows 启动脚本" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 路径配置
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$GameDir = Join-Path $ScriptDir "game"
$BuildDir = Join-Path $GameDir "build"
$QtPath = ""

# 检查CMake
Write-Host "[1/4] 检测系统环境..." -ForegroundColor Cyan
Write-Host ""
Write-Host "    检查 CMake..." -NoNewline
try {
    $cmakeVersion = (cmake --version | Select-String "version").ToString().Split()[2]
    Write-Host " [OK] CMake: $cmakeVersion" -ForegroundColor Green
    $hasCMake = $true
} catch {
    Write-Host " [!] CMake 未安装" -ForegroundColor Yellow
    $hasCMake = $false
}

# 检查编译器
Write-Host "    检查 C++ 编译器..." -NoNewline
$hasCompiler = $false
$useVS = $false
$useMinGW = $false

try {
    $null = cl 2>&1
    Write-Host " [OK] Visual Studio 编译器已安装" -ForegroundColor Green
    $hasCompiler = $true
    $useVS = $true
} catch {
    try {
        $null = g++ --version 2>&1
        Write-Host " [OK] MinGW G++ 已安装" -ForegroundColor Green
        $hasCompiler = $true
        $useMinGW = $true
    } catch {
        Write-Host " [!] C++ 编译器未安装" -ForegroundColor Yellow
        $hasCompiler = $false
    }
}

# 检查Qt
Write-Host "    检查 Qt6..." -NoNewline
function Find-Qt {
    # 尝试从PATH查找qmake
    try {
        $qmakePath = (Get-Command qmake -ErrorAction Stop).Source
        $qtBin = Split-Path $qmakePath
        $script:QtPath = Split-Path $qtBin
        return $true
    } catch {}

    # 尝试常见安装路径
    $qtVersions = @("6.8.0", "6.7.0", "6.6.0", "6.5.0", "6.4.0", "6.3.0", "6.2.0", "6.1.0", "6.0.0")
    $qtCompilers = @("msvc2022_64", "msvc2019_64", "mingw_64")
    $qtDrives = @("C:", "D:", "E:", $env:USERPROFILE)

    foreach ($drive in $qtDrives) {
        foreach ($version in $qtVersions) {
            foreach ($compiler in $qtCompilers) {
                $testPath = Join-Path $drive "Qt\$version\$compiler\bin\qmake.exe"
                if (Test-Path $testPath) {
                    $script:QtPath = Split-Path (Split-Path $testPath)
                    return $true
                }
            }
        }
    }

    return $false
}

$hasQt = Find-Qt
if ($hasQt) {
    Write-Host " [OK] Qt6: $QtPath" -ForegroundColor Green
} else {
    Write-Host " [!] Qt6 未安装" -ForegroundColor Yellow
}

Write-Host ""

# 检查依赖
if (-not $hasCMake -or -not $hasCompiler -or -not $hasQt) {
    Write-Host "========================================" -ForegroundColor Red
    Write-Host "  需要安装以下依赖:" -ForegroundColor Red
    Write-Host "========================================" -ForegroundColor Red
    Write-Host ""
    if (-not $hasCMake) { Write-Host "    - CMake (构建工具)" -ForegroundColor Yellow }
    if (-not $hasCompiler) { Write-Host "    - Visual Studio Build Tools (C++ 编译器)" -ForegroundColor Yellow }
    if (-not $hasQt) { Write-Host "    - Qt6 (图形界面框架)" -ForegroundColor Yellow }
    Write-Host ""
    Write-Host "请先安装以上依赖后再运行此脚本" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "安装指南:" -ForegroundColor Cyan
    Write-Host "  CMake: https://cmake.org/download/" -ForegroundColor White
    Write-Host "  Visual Studio: https://visualstudio.microsoft.com/downloads/" -ForegroundColor White
    Write-Host "  Qt6: https://www.qt.io/download-qt-installer" -ForegroundColor White
    Write-Host ""
    Read-Host "按回车键退出"
    exit 1
}

# 构建游戏
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  构建游戏" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 检查是否已构建
$exePath1 = Join-Path $BuildDir "bin\Release\PlaneWar.exe"
$exePath2 = Join-Path $BuildDir "bin\PlaneWar.exe"
$exePath = if (Test-Path $exePath1) { $exePath1 } elseif (Test-Path $exePath2) { $exePath2 } else { $null }

if ($exePath) {
    Write-Host "[OK] 游戏已构建，跳过" -ForegroundColor Green
} else {
    # 创建构建目录
    if (-not (Test-Path $BuildDir)) {
        New-Item -ItemType Directory -Path $BuildDir | Out-Null
    }
    Set-Location $BuildDir

    # 确定生成器
    if ($useVS) {
        $generator = "Visual Studio 17 2022"
    } elseif ($useMinGW) {
        $generator = "MinGW Makefiles"
    } else {
        $generator = "Visual Studio 17 2022"
    }

    Write-Host "[2/4] 配置 CMake..." -ForegroundColor Cyan
    cmake .. -G $generator -A x64 -DCMAKE_PREFIX_PATH="$QtPath" -DCMAKE_BUILD_TYPE=Release
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[错误] CMake 配置失败" -ForegroundColor Red
        Read-Host "按回车键退出"
        exit 1
    }

    Write-Host ""
    Write-Host "[3/4] 编译中 (这可能需要几分钟)..." -ForegroundColor Cyan
    cmake --build . --config Release --parallel
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[错误] 编译失败" -ForegroundColor Red
        Read-Host "按回车键退出"
        exit 1
    }

    Write-Host "[OK] 构建成功!" -ForegroundColor Green

    # 部署 Qt DLL
    Write-Host ""
    Write-Host "[4/4] 部署运行时库..." -ForegroundColor Cyan
    $exeDir = if (Test-Path (Join-Path $BuildDir "bin\Release")) { Join-Path $BuildDir "bin\Release" } else { Join-Path $BuildDir "bin" }
    $windeployqt = Join-Path $QtPath "bin\windeployqt.exe"
    
    if (Test-Path $windeployqt) {
        $exeToDeploy = Join-Path $exeDir "PlaneWar.exe"
        & $windeployqt $exeToDeploy --no-translations 2>&1 | Out-Null
        Write-Host "[OK] Qt 运行库已部署" -ForegroundColor Green
    }

    # 更新exePath
    $exePath1 = Join-Path $BuildDir "bin\Release\PlaneWar.exe"
    $exePath2 = Join-Path $BuildDir "bin\PlaneWar.exe"
    $exePath = if (Test-Path $exePath1) { $exePath1 } elseif (Test-Path $exePath2) { $exePath2 } else { $null }
}

# 启动游戏
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  启动游戏" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  游戏操作说明:" -ForegroundColor Cyan
Write-Host ""
Write-Host "    移动     方向键 / WASD" -ForegroundColor White
Write-Host "    射击     空格键" -ForegroundColor White
Write-Host "    炸弹     B 键" -ForegroundColor White
Write-Host "    暂停     ESC / P 键" -ForegroundColor White
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

if ($exePath -and (Test-Path $exePath)) {
    Write-Host "[OK] 正在启动游戏..." -ForegroundColor Green
    Start-Process $exePath
    Write-Host "[OK] 游戏已启动!" -ForegroundColor Green
} else {
    Write-Host "[错误] 找不到游戏可执行文件" -ForegroundColor Red
    Read-Host "按回车键退出"
    exit 1
}

Write-Host ""
Read-Host "按回车键退出"
