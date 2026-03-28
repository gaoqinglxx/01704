#!/usr/bin/env bash
#
# Plane War 游戏运行脚本
#
# 使用方法: ./run.sh
#

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
BUILD_DIR="$PROJECT_ROOT/game/build"
EXECUTABLE="$BUILD_DIR/bin/PlaneWar"

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 打印横幅
print_banner() {
    echo -e "${CYAN}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║              ✈️  Plane War - 飞机大战  ✈️                    ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# 主函数
main() {
    print_banner
    
    # 检查可执行文件是否存在
    if [ ! -f "$EXECUTABLE" ]; then
        log_error "游戏尚未构建!"
        echo ""
        echo "请先运行构建脚本:"
        echo "  ./scripts/build.sh"
        echo ""
        exit 1
    fi
    
    # macOS 特殊处理
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # 检查 Qt 库路径
        if command -v brew >/dev/null 2>&1; then
            QT_PATH=$(brew --prefix qt@6 2>/dev/null || echo "")
            if [ -n "$QT_PATH" ] && [ -d "$QT_PATH/lib" ]; then
                export DYLD_LIBRARY_PATH="$QT_PATH/lib:$DYLD_LIBRARY_PATH"
                export QT_PLUGIN_PATH="$QT_PATH/plugins"
            fi
        fi
    fi
    
    log_info "启动游戏..."
    log_info "操作说明:"
    echo "  移动: WASD / 方向键"
    echo "  射击: 空格"
    echo "  炸弹: B"
    echo "  暂停: ESC / P"
    echo ""
    
    # 切换到构建目录运行（确保相对路径正确）
    cd "$BUILD_DIR/bin"
    
    # 运行游戏
    exec ./PlaneWar
}

main "$@"
