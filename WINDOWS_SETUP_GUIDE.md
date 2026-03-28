# Windows 开发环境配置指南

## 概述
本指南将帮助您在 Windows 系统上配置飞机大战项目的开发环境。

## 所需依赖
- **CMake**：构建工具
- **Visual Studio Build Tools**：C++ 编译器（推荐）
- **Qt 6**：图形界面框架

---

## 第一步：安装 Visual Studio Build Tools（C++ 编译器）

### 下载与安装
1. 访问 [Visual Studio 下载页面](https://visualstudio.microsoft.com/downloads/)
2. 下载 "Build Tools for Visual Studio 2022"
3. 运行安装程序
4. 在工作负载中选择：
   - **使用 C++ 的桌面开发**（Desktop development with C++）
5. 点击安装

### 验证安装
打开 "x64 Native Tools Command Prompt for VS 2022" 并运行：
```cmd
cl
```
如果看到编译器版本信息，说明安装成功。

---

## 第二步：安装 CMake

### 下载与安装
1. 访问 [CMake 下载页面](https://cmake.org/download/)
2. 下载 Windows x64 Installer（例如：cmake-3.28.1-windows-x86_64.msi）
3. 运行安装程序
4. **重要**：在安装选项中选择 "Add CMake to the system PATH for all users"

### 验证安装
打开新的命令提示符或 PowerShell，运行：
```cmd
cmake --version
```
如果看到 CMake 版本信息，说明安装成功。

---

## 第三步：安装 Qt 6

### 下载与安装
1. 访问 [Qt 下载页面](https://www.qt.io/download-qt-installer)
2. 下载 Qt Online Installer
3. 运行安装程序
4. 注册或登录 Qt 账号（免费）
5. 在安装组件中选择：
   - **Qt 6.8.0**（或最新的 Qt 6 版本）
   - **MSVC 2022 64-bit**（如果使用 Visual Studio）
   - **MinGW 11.2.0 64-bit**（如果使用 MinGW，可选）
   - **Qt Tools** 下的 **Qt Creator**（可选，用于开发）

### 配置环境变量
将 Qt 的 bin 目录添加到系统 PATH：
- 例如：`C:\Qt\6.8.0\msvc2022_64\bin`

### 验证安装
打开新的命令提示符或 PowerShell，运行：
```cmd
qmake --version
```
如果看到 qmake 版本信息，说明安装成功。

---

## 第四步：验证所有依赖

### 方法 1：使用启动脚本
在项目根目录运行：
```cmd
start.bat
```

### 方法 2：手动验证
在命令提示符中依次运行：
```cmd
cmake --version
cl
qmake --version
```

如果所有命令都能正常显示版本信息，说明环境配置完成。

---

## 常见问题

### 1. CMake 找不到 Qt
确保 Qt 的 bin 目录已添加到系统 PATH，或者在运行 CMake 时指定 Qt 路径：
```cmd
cmake .. -DCMAKE_PREFIX_PATH="C:\Qt\6.8.0\msvc2022_64"
```

### 2. 编译器找不到
确保使用正确的命令提示符：
- Visual Studio：使用 "x64 Native Tools Command Prompt for VS 2022"
- MinGW：确保 MinGW 的 bin 目录在 PATH 中

### 3. 缺少 DLL 文件
运行 `windeployqt.exe` 工具部署 Qt 运行库：
```cmd
windeployqt.exe PlaneWar.exe
```

---

## 构建和运行

### 自动构建（推荐）
直接运行启动脚本：
```cmd
start.bat
```

### 手动构建
```cmd
cd game
mkdir build
cd build
cmake .. -DCMAKE_BUILD_TYPE=Release
cmake --build . --config Release --parallel
cd bin\Release
PlaneWar.exe
```

---

## 备选方案：使用 PowerShell 脚本

如果批处理脚本有问题，可以使用 PowerShell 脚本：
```powershell
# 右键 -> 使用 PowerShell 运行
.\start_simple.ps1
```

---

## 获取帮助

如果遇到问题，请检查：
1. 所有依赖是否正确安装
2. 环境变量是否正确配置
3. 是否使用了正确的命令提示符
4. Qt 版本是否为 6.x

---

## 系统要求

- **操作系统**：Windows 10 或更高版本
- **内存**：建议 8GB 或更多
- **磁盘空间**：至少 10GB（Qt 安装需要较大空间）
- **处理器**：64位处理器
