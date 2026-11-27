# Cloak（隐衣）

> **Hide in plain sight.**（藏于众目之下。）

Cloak 是一款原生 macOS 视觉隐私保护工具，基于 **Swift + SwiftUI + AppKit** 构建，采用深灰与黑色的 macOS 原生极简设计语言。

## 界面预览

| 应用伪装列表 | 伪装预设库 |
| :---: | :---: |
| ![应用伪装列表](docs/screenshots/apps.png) | ![伪装预设库](docs/screenshots/presets.png) |
| **隐私场景模式** | **偏好与扩展** |
| ![隐私场景模式](docs/screenshots/modes.png) | ![偏好与扩展](docs/screenshots/settings.png) |

## MVP 已实现功能

- **一键伪装 / 一键恢复**：无损替换应用图标（`NSWorkspace.setIcon`）及 Dock 悬停应用名称（`com.apple.dock.plist`），**不修改目标应用内部 `Info.plist`，不破坏应用代码签名**，随时一键还原。
- **8 套内置极简伪装预设**：备忘录、计算器、终端、活动监视器、文档归档、系统诊断、日程表、日志控制台；同时支持导入自定义图片或直接借用其他 `.app` 的图标。
- **隐私场景模式**：支持「工作模式 / 个人模式」一键切换，以及一键快速隐藏所有正在运行的受管应用窗口。
- **全局快捷键**：`⌃⌥⌘C`（Control + Option + Command + C）可在任意应用中瞬时切换隐匿/恢复状态（无需辅助功能权限）。
- **启动自动伪装 & 持久化恢复**：自动记录原始 Dock 名称与配置状态至 `~/Library/Application Support/Cloak`，退出重启后仍可准确一键恢复。

## 编译与运行

```bash
# 重新生成 Xcode 工程（修改 project.yml 后）
xcodegen generate

# 命令行编译
xcodebuild -project Cloak.xcodeproj -scheme Cloak -configuration Debug -derivedDataPath build CODE_SIGNING_ALLOWED=NO build

# 或直接使用 Xcode 打开运行
open Cloak.xcodeproj
```

## 打包 DMG

```bash
# 一键编译 Universal（arm64 + x86_64）并打包为 dist/Cloak-<version>.dmg
make dmg

# 其他目标
make app      # 仅编译 Release 通用二进制
make project  # 修改 project.yml 后重新生成 Xcode 工程
make clean    # 清理 build/ 与 dist/
```

DMG 内含 `Cloak.app` 与指向 `/Applications` 的快捷方式，拖入即可安装。

## 项目结构

- `Cloak/App/`：应用入口与生命周期代理
- `Cloak/Models/`：应用规则、伪装预设与模式数据模型
- `Cloak/Services/`：无损伪装引擎、Dock 标签服务、图标渲染器、应用扫描与全局快捷键管理
- `Cloak/ViewModels/`：状态管理与持久化协调器（`CloakStore`）
- `Cloak/Views/`：极简深色桌面主窗、伪装预设库、隐私模式页、偏好与扩展页
