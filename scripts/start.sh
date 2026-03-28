#!/usr/bin/env bash
#
# Plane War 游戏一键启动脚本
# 自动检测环境、安装依赖、构建并运行游戏
#
# 使用方法: chmod +x start.sh && ./start.sh
#

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${CYAN}[STEP]${NC} $1"
}

# 打印横幅
print_banner() {
    clear
    echo -e "${PURPLE}"
    echo "╔══════════════════════════════════════════════════════════════════╗"
    echo "║                                                                  ║"
    echo "║      ██████╗ ██╗      █████╗ ███╗   ██╗███████╗                  ║"
    echo "║      ██╔══██╗██║     ██╔══██╗████╗  ██║██╔════╝                  ║"
    echo "║      ██████╔╝██║     ███████║██╔██╗ ██║█████╗                    ║"
    echo "║      ██╔═══╝ ██║     ██╔══██║██║╚██╗██║██╔══╝                    ║"
    echo "║      ██║     ███████╗██║  ██║██║ ╚████║███████╗                  ║"
    echo "║      ╚═╝     ╚══════╝╚═╝  ╚═╝╚═╝  ╚═══╝╚══════╝                  ║"
    echo "║                                                                  ║"
    echo "║      ██╗    ██╗ █████╗ ██████╗                                   ║"
    echo "║      ██║    ██║██╔══██╗██╔══██╗                                  ║"
    echo "║      ██║ █╗ ██║███████║██████╔╝                                  ║"
    echo "║      ██║███╗██║██╔══██║██╔══██╗                                  ║"
    echo "║      ╚███╔███╔╝██║  ██║██║  ██║                                  ║"
    echo "║       ╚══╝╚══╝ ╚═╝  ╚═╝╚═╝  ╚═╝                                  ║"
    echo "║                                                                  ║"
    echo "║                    ✈️  飞机大战 - 一键启动  ✈️                    ║"
    echo "║                                                                  ║"
    echo "╚══════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""
}

# 检查依赖是否已安装
check_dependencies() {
    local missing=false
    
    # 检查 CMake
    if ! command -v cmake >/dev/null 2>&1; then
        log_warn "CMake 未安装"
        missing=true
    fi
    
    # 检查编译器
    if ! command -v g++ >/dev/null 2>&1 && ! command -v clang++ >/dev/null 2>&1; then
        log_warn "C++ 编译器未安装"
        missing=true
    fi
    
    # 检查 Qt
    local qt_found=false
    if command -v qmake6 >/dev/null 2>&1 || command -v qmake >/dev/null 2>&1; then
        qt_found=true
    fi
    
    # macOS 检查 Homebrew Qt
    if [[ "$OSTYPE" == "darwin"* ]] && command -v brew >/dev/null 2>&1; then
        if brew --prefix qt@6 >/dev/null 2>&1; then
            qt_found=true
        fi
    fi
    
    if [ "$qt_found" = false ]; then
        log_warn "Qt 未安装"
        missing=true
    fi
    
    if [ "$missing" = true ]; then
        return 1
    fi
    return 0
}

# 主函数
main() {
    print_banner
    
    cd "$PROJECT_ROOT"
    
    # Step 1: 检查依赖
    log_step "检查系统依赖..."
    if ! check_dependencies; then
        echo ""
        log_info "需要安装依赖，是否自动安装? [Y/n]"
        read -r response
        response=${response:-Y}
        
        if [[ "$response" =~ ^[Yy]$ ]]; then
            log_step "运行环境配置脚本..."
            bash "$SCRIPT_DIR/setup.sh"
        else
            log_error "请手动安装依赖后重试"
            exit 1
        fi
    else
        log_info "所有依赖已安装 ✓"
    fi
    
    echo ""
    
    # Step 2: 构建游戏
    BUILD_DIR="$PROJECT_ROOT/game/build"
    EXECUTABLE="$BUILD_DIR/bin/PlaneWar"
    
    if [ -f "$EXECUTABLE" ]; then
        log_info "检测到已构建的游戏"
        echo -n "是否重新构建? [y/N] "
        read -r rebuild
        if [[ "$rebuild" =~ ^[Yy]$ ]]; then
            log_step "重新构建游戏..."
            bash "$SCRIPT_DIR/build.sh" clean
            bash "$SCRIPT_DIR/build.sh"
        fi
    else
        log_step "构建游戏..."
        bash "$SCRIPT_DIR/build.sh"
    fi
    
    echo ""
    
    # Step 3: 运行游戏
    log_step "启动游戏..."
    sleep 1
    
    bash "$SCRIPT_DIR/run.sh"
}

main "$@"
