#!/usr/bin/env bash
#
# Plane War 游戏一键环境配置脚本
# 支持 macOS, Ubuntu/Debian, CentOS/RHEL/Fedora, Arch Linux, Windows (WSL/MSYS2)
#
# 使用方法: chmod +x setup.sh && ./setup.sh
#

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# 日志函数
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
    echo -e "${PURPLE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                                                              ║"
    echo "║       ✈️  飞机大战 (Plane War) - 环境配置脚本  ✈️            ║"
    echo "║                                                              ║"
    echo "║       支持系统: macOS, Ubuntu, CentOS, Arch, Windows         ║"
    echo "║                                                              ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# 检测操作系统
detect_os() {
    if [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
        log_info "检测到操作系统: macOS"
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        if [ -f /etc/os-release ]; then
            . /etc/os-release
            case $ID in
                ubuntu|debian|linuxmint|pop)
                    OS="debian"
                    log_info "检测到操作系统: $NAME"
                    ;;
                centos|rhel|fedora|rocky|almalinux)
                    OS="rhel"
                    log_info "检测到操作系统: $NAME"
                    ;;
                arch|manjaro|endeavouros)
                    OS="arch"
                    log_info "检测到操作系统: $NAME"
                    ;;
                *)
                    OS="unknown"
                    log_warn "未知的 Linux 发行版: $ID"
                    ;;
            esac
        else
            OS="unknown"
            log_warn "无法检测 Linux 发行版"
        fi
    elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" ]]; then
        OS="windows"
        log_info "检测到操作系统: Windows (MSYS2/Cygwin)"
    else
        OS="unknown"
        log_error "不支持的操作系统: $OSTYPE"
        exit 1
    fi
}

# 检查命令是否存在
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# macOS 依赖安装
install_macos_deps() {
    log_step "正在配置 macOS 环境..."
    
    # 检查并安装 Homebrew
    if ! command_exists brew; then
        log_info "正在安装 Homebrew..."
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    fi
    
    log_info "正在安装依赖..."
    brew update
    brew install cmake qt@6
    
    # 设置 Qt 环境变量
    QT_PATH=$(brew --prefix qt@6)
    log_info "Qt 安装路径: $QT_PATH"
    
    # 添加到 shell 配置
    SHELL_RC=""
    if [ -f ~/.zshrc ]; then
        SHELL_RC=~/.zshrc
    elif [ -f ~/.bashrc ]; then
        SHELL_RC=~/.bashrc
    fi
    
    if [ -n "$SHELL_RC" ]; then
        if ! grep -q "Qt6" "$SHELL_RC"; then
            echo "" >> "$SHELL_RC"
            echo "# Qt6 配置 (Plane War)" >> "$SHELL_RC"
            echo "export PATH=\"$QT_PATH/bin:\$PATH\"" >> "$SHELL_RC"
            echo "export CMAKE_PREFIX_PATH=\"$QT_PATH\"" >> "$SHELL_RC"
            log_info "已添加 Qt 环境变量到 $SHELL_RC"
        fi
    fi
    
    export PATH="$QT_PATH/bin:$PATH"
    export CMAKE_PREFIX_PATH="$QT_PATH"
}

# Debian/Ubuntu 依赖安装
install_debian_deps() {
    log_step "正在配置 Debian/Ubuntu 环境..."
    
    sudo apt-get update
    sudo apt-get install -y \
        build-essential \
        cmake \
        git \
        qt6-base-dev \
        qt6-base-dev-tools \
        libgl1-mesa-dev \
        libxkbcommon-dev \
        libxkbcommon-x11-0 \
        libxcb-cursor0 \
        libxcb-icccm4 \
        libxcb-image0 \
        libxcb-keysyms1 \
        libxcb-render-util0 \
        libxcb-shape0 \
        libxcb-xinerama0 \
        libxcb-xkb1
}

# RHEL/CentOS/Fedora 依赖安装
install_rhel_deps() {
    log_step "正在配置 RHEL/CentOS/Fedora 环境..."
    
    if command_exists dnf; then
        sudo dnf install -y \
            gcc-c++ \
            cmake \
            git \
            qt6-qtbase-devel \
            mesa-libGL-devel \
            libxkbcommon-devel \
            libxkbcommon-x11
    else
        sudo yum install -y \
            gcc-c++ \
            cmake3 \
            git \
            qt6-qtbase-devel \
            mesa-libGL-devel
    fi
}

# Arch Linux 依赖安装
install_arch_deps() {
    log_step "正在配置 Arch Linux 环境..."
    
    sudo pacman -Syu --noconfirm
    sudo pacman -S --noconfirm \
        base-devel \
        cmake \
        git \
        qt6-base \
        mesa \
        libxkbcommon \
        libxkbcommon-x11
}

# Windows (MSYS2) 依赖安装
install_windows_deps() {
    log_step "正在配置 Windows (MSYS2) 环境..."
    
    pacman -Syu --noconfirm
    pacman -S --noconfirm \
        mingw-w64-x86_64-toolchain \
        mingw-w64-x86_64-cmake \
        mingw-w64-x86_64-qt6-base \
        git
}

# 安装依赖
install_dependencies() {
    log_step "正在安装系统依赖..."
    
    case $OS in
        macos)
            install_macos_deps
            ;;
        debian)
            install_debian_deps
            ;;
        rhel)
            install_rhel_deps
            ;;
        arch)
            install_arch_deps
            ;;
        windows)
            install_windows_deps
            ;;
        *)
            log_error "不支持的操作系统"
            exit 1
            ;;
    esac
    
    log_info "依赖安装完成!"
}

# 验证安装
verify_installation() {
    log_step "正在验证安装..."
    
    local success=true
    
    # 检查 CMake
    if command_exists cmake; then
        log_info "✓ CMake: $(cmake --version | head -n 1)"
    else
        log_error "✗ CMake 未找到"
        success=false
    fi
    
    # 检查 Qt
    if command_exists qmake6 || command_exists qmake; then
        if command_exists qmake6; then
            log_info "✓ Qt: $(qmake6 --version | tail -n 1)"
        else
            log_info "✓ Qt: $(qmake --version | tail -n 1)"
        fi
    else
        log_warn "⚠ qmake 未在 PATH 中, 但 Qt 可能已安装"
    fi
    
    # 检查编译器
    if command_exists g++; then
        log_info "✓ G++: $(g++ --version | head -n 1)"
    elif command_exists clang++; then
        log_info "✓ Clang++: $(clang++ --version | head -n 1)"
    else
        log_error "✗ C++ 编译器未找到"
        success=false
    fi
    
    if [ "$success" = true ]; then
        log_info "所有依赖验证通过!"
        return 0
    else
        log_error "部分依赖验证失败"
        return 1
    fi
}

# 打印后续步骤
print_next_steps() {
    echo ""
    echo -e "${GREEN}════════════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}  环境配置完成! 请执行以下命令构建和运行游戏:${NC}"
    echo -e "${GREEN}════════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo -e "  ${CYAN}1. 构建游戏:${NC}"
    echo "     ./scripts/build.sh"
    echo ""
    echo -e "  ${CYAN}2. 运行游戏:${NC}"
    echo "     ./scripts/run.sh"
    echo ""
    echo -e "  ${CYAN}3. 运行测试:${NC}"
    echo "     ./scripts/test.sh"
    echo ""
    
    if [ "$OS" = "macos" ]; then
        echo -e "  ${YELLOW}注意: 如果 Qt 命令未生效, 请重新打开终端或执行:${NC}"
        echo "     source ~/.zshrc  # 或 source ~/.bashrc"
        echo ""
    fi
}

# 主函数
main() {
    print_banner
    
    # 获取脚本所在目录
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
    
    cd "$PROJECT_ROOT"
    
    detect_os
    install_dependencies
    verify_installation
    print_next_steps
}

# 运行主函数
main "$@"
