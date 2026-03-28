#!/usr/bin/env bash
#
# Plane War 游戏构建脚本
# 支持 Debug/Release 构建，以及测试构建
#
# 使用方法: 
#   ./build.sh           # 默认 Release 构建
#   ./build.sh debug     # Debug 构建
#   ./build.sh test      # 构建测试
#   ./build.sh clean     # 清理构建
#   ./build.sh all       # 构建游戏和测试
#

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# 配置
BUILD_TYPE="${1:-release}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
GAME_DIR="$PROJECT_ROOT/game"
BUILD_DIR="$GAME_DIR/build"
TEST_BUILD_DIR="$GAME_DIR/build-test"

# 获取 CPU 核心数
if [[ "$OSTYPE" == "darwin"* ]]; then
    NPROC=$(sysctl -n hw.ncpu)
else
    NPROC=$(nproc 2>/dev/null || echo 4)
fi

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${CYAN}[BUILD]${NC} $1"
}

# 打印横幅
print_banner() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║           ✈️  Plane War - Build Script  ✈️                   ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# 检测 Qt 路径
detect_qt_path() {
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS - 检查 Homebrew Qt
        if command -v brew >/dev/null 2>&1; then
            QT_PATH=$(brew --prefix qt@6 2>/dev/null || echo "")
            if [ -n "$QT_PATH" ] && [ -d "$QT_PATH" ]; then
                CMAKE_PREFIX_PATH="$QT_PATH"
                export CMAKE_PREFIX_PATH
                log_info "使用 Homebrew Qt: $QT_PATH"
                return
            fi
        fi
    fi
    
    # 尝试其他常见路径
    for path in /usr/lib/qt6 /usr/local/qt6 "$HOME/Qt/6.*/gcc_64" "$HOME/Qt/6.*/clang_64"; do
        if [ -d "$path" ]; then
            CMAKE_PREFIX_PATH="$path"
            export CMAKE_PREFIX_PATH
            log_info "使用 Qt: $path"
            return
        fi
    done
    
    log_info "使用系统默认 Qt 路径"
}

# 清理构建
clean_build() {
    log_step "清理构建目录..."
    rm -rf "$BUILD_DIR"
    rm -rf "$TEST_BUILD_DIR"
    log_info "清理完成!"
}

# 构建游戏
build_game() {
    local cmake_build_type="Release"
    if [ "$1" = "debug" ]; then
        cmake_build_type="Debug"
    fi
    
    log_step "构建游戏 ($cmake_build_type)..."
    
    detect_qt_path
    
    mkdir -p "$BUILD_DIR"
    cd "$BUILD_DIR"
    
    log_info "运行 CMake..."
    if [ -n "$CMAKE_PREFIX_PATH" ]; then
        cmake .. -DCMAKE_BUILD_TYPE="$cmake_build_type" -DCMAKE_PREFIX_PATH="$CMAKE_PREFIX_PATH"
    else
        cmake .. -DCMAKE_BUILD_TYPE="$cmake_build_type"
    fi
    
    log_info "编译中... (使用 $NPROC 个核心)"
    cmake --build . --parallel "$NPROC"
    
    log_info "构建完成!"
    log_info "可执行文件: $BUILD_DIR/bin/PlaneWar"
}

# 构建测试
build_test() {
    log_step "构建测试..."
    
    detect_qt_path
    
    mkdir -p "$TEST_BUILD_DIR"
    cd "$TEST_BUILD_DIR"
    
    log_info "运行 CMake (测试)..."
    if [ -n "$CMAKE_PREFIX_PATH" ]; then
        cmake .. -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH="$CMAKE_PREFIX_PATH" -DBUILD_TESTS=ON
    else
        cmake .. -DCMAKE_BUILD_TYPE=Debug -DBUILD_TESTS=ON
    fi
    
    log_info "编译测试..."
    cmake --build . --parallel "$NPROC" --target PlaneWarTests
    
    log_info "测试构建完成!"
    log_info "测试可执行文件: $TEST_BUILD_DIR/bin/PlaneWarTests"
}

# 显示帮助
show_help() {
    echo "用法: $0 [命令]"
    echo ""
    echo "命令:"
    echo "  release  构建 Release 版本 (默认)"
    echo "  debug    构建 Debug 版本"
    echo "  test     构建测试"
    echo "  all      构建游戏和测试"
    echo "  clean    清理构建目录"
    echo "  help     显示此帮助信息"
}

# 主函数
main() {
    print_banner
    
    case "$BUILD_TYPE" in
        release)
            build_game release
            ;;
        debug)
            build_game debug
            ;;
        test)
            build_test
            ;;
        all)
            build_game release
            build_test
            ;;
        clean)
            clean_build
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            log_error "未知命令: $BUILD_TYPE"
            show_help
            exit 1
            ;;
    esac
}

main "$@"
