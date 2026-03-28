#!/usr/bin/env bash
#
# Plane War 游戏测试脚本
#
# 使用方法: 
#   ./test.sh           # 运行所有测试
#   ./test.sh verbose   # 详细模式
#

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

VERBOSE="${1:-}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
BUILD_DIR="$PROJECT_ROOT/game/build-test"
TEST_EXECUTABLE="$BUILD_DIR/bin/PlaneWarTests"

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${CYAN}[TEST]${NC} $1"
}

# 打印横幅
print_banner() {
    echo -e "${CYAN}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║           ✈️  Plane War - Test Runner  ✈️                    ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# 主函数
main() {
    print_banner
    
    # 检查测试是否已构建
    if [ ! -f "$TEST_EXECUTABLE" ]; then
        log_info "测试尚未构建，正在构建..."
        "$SCRIPT_DIR/build.sh" test
    fi
    
    log_step "运行测试..."
    echo ""
    
    # 设置 Qt 环境
    if [[ "$OSTYPE" == "darwin"* ]]; then
        if command -v brew >/dev/null 2>&1; then
            QT_PATH=$(brew --prefix qt@6 2>/dev/null || echo "")
            if [ -n "$QT_PATH" ] && [ -d "$QT_PATH/lib" ]; then
                export DYLD_LIBRARY_PATH="$QT_PATH/lib:$DYLD_LIBRARY_PATH"
                export QT_PLUGIN_PATH="$QT_PATH/plugins"
            fi
        fi
    fi
    
    # 运行测试
    cd "$BUILD_DIR/bin"
    
    if [ "$VERBOSE" = "verbose" ] || [ "$VERBOSE" = "-v" ]; then
        ./PlaneWarTests -v2
    else
        ./PlaneWarTests
    fi
    
    TEST_RESULT=$?
    
    echo ""
    if [ $TEST_RESULT -eq 0 ]; then
        log_info "所有测试通过! ✓"
    else
        log_error "部分测试失败! ✗"
    fi
    
    return $TEST_RESULT
}

main "$@"
