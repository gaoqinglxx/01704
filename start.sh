#!/usr/bin/env bash
#
# ✈️ 飞机大战 - 傻瓜式一键启动脚本 ✈️
#
# 自动处理一切：检测环境、安装依赖、构建运行
# 支持系统: macOS, Ubuntu/Debian, CentOS/Fedora, Arch Linux
#
# 使用方法: ./start.sh
#

# ==================== 颜色定义 ====================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m'

# ==================== 全局变量 ====================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$SCRIPT_DIR"
GAME_DIR="$PROJECT_ROOT/game"
BUILD_DIR="$GAME_DIR/build"
EXECUTABLE=""
OS=""

# 检查是否为交互模式
AUTO_MODE=false
if [[ ! -t 0 ]]; then
    AUTO_MODE=true
fi

# ==================== 日志函数 ====================
log_info() { echo -e "${GREEN}[✓]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[!]${NC} $1"; }
log_error() { echo -e "${RED}[✗]${NC} $1"; }
log_step() { echo -e "${CYAN}[➤]${NC} $1"; }
log_title() {
    echo ""
    echo -e "${WHITE}══════════════════════════════════════════════════════════════${NC}"
    echo -e "${WHITE}  $1${NC}"
    echo -e "${WHITE}══════════════════════════════════════════════════════════════${NC}"
}

# ==================== 横幅 ====================
print_banner() {
    clear 2>/dev/null || true
    echo -e "${PURPLE}"
    cat << 'EOF'
    ╔═══════════════════════════════════════════════════════════════════╗
    ║                                                                   ║
    ║      ██████╗ ██╗      █████╗ ███╗   ██╗███████╗                   ║
    ║      ██╔══██╗██║     ██╔══██╗████╗  ██║██╔════╝                   ║
    ║      ██████╔╝██║     ███████║██╔██╗ ██║█████╗                     ║
    ║      ██╔═══╝ ██║     ██╔══██║██║╚██╗██║██╔══╝                     ║
    ║      ██║     ███████╗██║  ██║██║ ╚████║███████╗                   ║
    ║      ╚═╝     ╚══════╝╚═╝  ╚═╝╚═╝  ╚═══╝╚══════╝                   ║
    ║                                                                   ║
    ║      ██╗    ██╗ █████╗ ██████╗                                    ║
    ║      ██║    ██║██╔══██╗██╔══██╗                                   ║
    ║      ██║ █╗ ██║███████║██████╔╝                                   ║
    ║      ██║███╗██║██╔══██║██╔══██╗                                   ║
    ║      ╚███╔███╔╝██║  ██║██║  ██║                                   ║
    ║       ╚══╝╚══╝ ╚═╝  ╚═╝╚═╝  ╚═╝                                   ║
    ║                                                                   ║
    ║                   ✈️  飞机大战 - 一键启动  ✈️                      ║
    ║                                                                   ║
    ╚═══════════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
    echo ""
}

# ==================== 检查命令是否存在 ====================
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# ==================== 检测操作系统 ====================
detect_os() {
    if [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
        EXECUTABLE="$BUILD_DIR/bin/PlaneWar.app"
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        if [ -f /etc/os-release ]; then
            . /etc/os-release
            case $ID in
                ubuntu|debian|linuxmint|pop) OS="debian" ;;
                centos|rhel|fedora|rocky|almalinux) OS="rhel" ;;
                arch|manjaro|endeavouros) OS="arch" ;;
                *) OS="debian" ;;
            esac
        else
            OS="debian"
        fi
        EXECUTABLE="$BUILD_DIR/bin/PlaneWar"
    elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" ]]; then
        OS="windows"
        EXECUTABLE="$BUILD_DIR/bin/PlaneWar.exe"
    else
        OS="unknown"
        EXECUTABLE="$BUILD_DIR/bin/PlaneWar"
    fi
}

# ==================== 检查本地依赖是否完整 ====================
check_local_deps() {
    local has_cmake=false
    local has_compiler=false
    local has_qt=false
    
    command_exists cmake && has_cmake=true
    (command_exists clang++ || command_exists g++) && has_compiler=true
    
    if [[ "$OS" == "macos" ]]; then
        if command_exists brew; then
            local qt_path=$(brew --prefix qt@6 2>/dev/null || brew --prefix qt 2>/dev/null || echo "")
            [ -n "$qt_path" ] && [ -d "$qt_path" ] && has_qt=true
        fi
    else
        (command_exists qmake6 || command_exists qmake || dpkg -l 2>/dev/null | grep -q "qt6-base-dev") && has_qt=true
    fi
    
    $has_cmake && $has_compiler && $has_qt
}

# ==================== 显示环境状态 ====================
show_status() {
    log_step "检测系统环境..."
    
    case $OS in
        macos) log_info "操作系统: macOS" ;;
        debian) log_info "操作系统: Debian/Ubuntu" ;;
        rhel) log_info "操作系统: RHEL/CentOS/Fedora" ;;
        arch) log_info "操作系统: Arch Linux" ;;
        windows) log_info "操作系统: Windows" ;;
        *) log_warn "操作系统: 未知" ;;
    esac
    
    echo ""
    log_step "检查开发环境..."
    
    if command_exists cmake; then
        log_info "CMake: $(cmake --version 2>/dev/null | head -1 | grep -oE '[0-9]+\.[0-9]+' | head -1)"
    else
        log_warn "CMake: 未安装"
    fi
    
    if command_exists clang++; then
        log_info "编译器: clang++"
    elif command_exists g++; then
        log_info "编译器: g++"
    else
        log_warn "C++编译器: 未安装"
    fi
    
    if [[ "$OS" == "macos" ]]; then
        local qt_path=$(brew --prefix qt@6 2>/dev/null || brew --prefix qt 2>/dev/null || echo "")
        if [ -n "$qt_path" ] && [ -d "$qt_path" ]; then
            log_info "Qt6: 已安装"
        else
            log_warn "Qt6: 未安装"
        fi
    else
        if command_exists qmake6 || command_exists qmake; then
            log_info "Qt6: 已安装"
        elif dpkg -l 2>/dev/null | grep -q "qt6-base-dev"; then
            log_info "Qt6: 已安装"
        else
            log_warn "Qt6: 未安装"
        fi
    fi
}

# ==================== 安装本地依赖 ====================
install_local_deps() {
    log_title "安装本地依赖"
    
    case $OS in
        macos) install_macos_deps ;;
        debian) install_debian_deps ;;
        rhel) install_rhel_deps ;;
        arch) install_arch_deps ;;
        *)
            log_error "不支持自动安装，请手动安装 CMake、Qt6 和 C++ 编译器"
            exit 1
            ;;
    esac
    
    echo ""
    log_info "依赖安装完成!"
}

install_macos_deps() {
    if ! xcode-select -p &>/dev/null; then
        log_step "安装 Xcode Command Line Tools..."
        xcode-select --install 2>/dev/null || true
        echo ""
        echo -e "${YELLOW}请在弹出的窗口中点击「安装」${NC}"
        echo "安装完成后，请重新运行此脚本"
        exit 0
    fi
    
    if ! command_exists brew; then
        log_step "安装 Homebrew..."
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        
        if [[ -f /opt/homebrew/bin/brew ]]; then
            eval "$(/opt/homebrew/bin/brew shellenv)"
            echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile 2>/dev/null || true
        elif [[ -f /usr/local/bin/brew ]]; then
            eval "$(/usr/local/bin/brew shellenv)"
        fi
    fi
    
    log_step "通过 Homebrew 安装依赖..."
    brew install cmake qt@6 2>/dev/null || brew upgrade cmake qt@6 2>/dev/null || true
    
    QT_PATH=$(brew --prefix qt@6 2>/dev/null || brew --prefix qt 2>/dev/null)
    export PATH="$QT_PATH/bin:$PATH"
    export CMAKE_PREFIX_PATH="$QT_PATH"
}

install_debian_deps() {
    log_step "更新软件包列表..."
    sudo apt-get update
    
    log_step "安装依赖..."
    sudo apt-get install -y \
        build-essential cmake git \
        qt6-base-dev qt6-base-dev-tools \
        libgl1-mesa-dev libxkbcommon-dev libxkbcommon-x11-0 \
        libxcb-cursor0 libxcb-icccm4 libxcb-image0 libxcb-keysyms1 \
        libxcb-render-util0 libxcb-shape0 libxcb-xinerama0 libxcb-xkb1 \
        2>/dev/null || {
            log_warn "部分包安装失败，尝试继续..."
        }
}

install_rhel_deps() {
    log_step "安装依赖..."
    if command_exists dnf; then
        sudo dnf install -y gcc-c++ cmake git qt6-qtbase-devel mesa-libGL-devel \
            libxkbcommon-devel libxkbcommon-x11 2>/dev/null || true
    else
        sudo yum install -y epel-release 2>/dev/null || true
        sudo yum install -y gcc-c++ cmake3 git qt6-qtbase-devel mesa-libGL-devel 2>/dev/null || true
        [ ! -f /usr/bin/cmake ] && sudo ln -sf /usr/bin/cmake3 /usr/bin/cmake 2>/dev/null || true
    fi
}

install_arch_deps() {
    log_step "安装依赖..."
    sudo pacman -Syu --noconfirm
    sudo pacman -S --noconfirm --needed base-devel cmake git qt6-base mesa libxkbcommon libxkbcommon-x11
}

# ==================== 设置 Qt 环境 ====================
setup_qt_env() {
    if [[ "$OS" == "macos" ]]; then
        QT_PATH=$(brew --prefix qt@6 2>/dev/null || brew --prefix qt 2>/dev/null || echo "")
        if [ -n "$QT_PATH" ] && [ -d "$QT_PATH" ]; then
            export PATH="$QT_PATH/bin:$PATH"
            export CMAKE_PREFIX_PATH="$QT_PATH"
        fi
    fi
}

# ==================== 本地构建 ====================
build_local() {
    log_title "构建游戏"
    
    setup_qt_env
    
    if [ -e "$EXECUTABLE" ]; then
        log_info "游戏已构建，跳过"
        return 0
    fi
    
    mkdir -p "$BUILD_DIR"
    cd "$BUILD_DIR"
    
    local nproc=4
    [[ "$OSTYPE" == "darwin"* ]] && nproc=$(sysctl -n hw.ncpu) || nproc=$(nproc 2>/dev/null || echo 4)
    
    log_step "配置 CMake..."
    if [ -n "$CMAKE_PREFIX_PATH" ]; then
        cmake .. -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="$CMAKE_PREFIX_PATH"
    else
        cmake .. -DCMAKE_BUILD_TYPE=Release
    fi
    
    log_step "编译中 (使用 $nproc 核心)..."
    cmake --build . --parallel "$nproc"
    
    cd "$PROJECT_ROOT"
    log_info "构建完成!"
}

# ==================== 本地运行 ====================
run_local() {
    log_title "启动游戏"
    
    if [ ! -e "$EXECUTABLE" ]; then
        log_error "可执行文件不存在: $EXECUTABLE"
        exit 1
    fi
    
    print_controls
    
    if [[ "$OS" == "macos" ]]; then
        open "$EXECUTABLE"
    else
        export QT_QPA_PLATFORM=xcb 2>/dev/null || true
        "$EXECUTABLE" &
        disown 2>/dev/null || true
    fi
    
    echo ""
    log_info "游戏已启动！请查看游戏窗口"
}

# ==================== 打印操作说明 ====================
print_controls() {
    echo ""
    echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"
    echo -e "${WHITE}  游戏操作说明:${NC}"
    echo ""
    echo -e "    ${GREEN}移动${NC}     方向键 / WASD"
    echo -e "    ${GREEN}射击${NC}     空格键"
    echo -e "    ${GREEN}炸弹${NC}     B 键"
    echo -e "    ${GREEN}暂停${NC}     ESC / P 键"
    echo ""
    echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"
    echo ""
    log_info "正在启动游戏..."
    sleep 1
}

# ==================== 主函数 ====================
main() {
    print_banner
    
    cd "$PROJECT_ROOT"
    
    # 1. 检测操作系统
    detect_os
    
    # 2. 显示环境状态
    show_status
    
    # 3. 检查依赖，不足则安装
    echo ""
    if ! check_local_deps; then
        log_title "安装依赖"
        
        if $AUTO_MODE; then
            echo -e "  ${YELLOW}自动模式：将自动安装本地依赖${NC}"
            install_local_deps
        else
            echo -e "  ${YELLOW}未检测到完整的开发环境${NC}"
            echo ""
            echo -e "  将自动安装: CMake、Qt6、C++ 编译器"
            echo ""
            read -p "$(echo -e ${CYAN}"是否继续? [Y/n] "${NC})" response
            response=${response:-Y}
            
            if [[ "$response" =~ ^[Yy]$ ]]; then
                install_local_deps
            else
                log_error "用户取消安装"
                exit 1
            fi
        fi
        
        # 重新检测
        if ! check_local_deps; then
            log_error "依赖安装可能不完整，请检查错误信息"
            exit 1
        fi
    fi
    
    # 4. 构建游戏
    build_local
    
    # 5. 运行游戏
    run_local
}

# ==================== 执行 ====================
main "$@"
