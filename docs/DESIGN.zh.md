# ContextMenu — 设计文档

> 中文 | [English](DESIGN.md)

## 1. 概述

ContextMenu 是一款 macOS 应用，通过 FinderSync 扩展自定义 Finder 右键菜单。用户可以通过标签页界面管理自定义 Shell 脚本、文件模板、文件夹快捷方式和快捷操作。

## 2. 架构

```
┌──────────────────────────────────────────────────────┐
│                   ContextMenu.app                     │
│                                                      │
│  ┌─────────────────┐   ┌───────────────────────────┐ │
│  │   主 App          │   │  FinderSync 扩展           │ │
│  │   （非沙盒）       │   │  （沙盒）                   │ │
│  │                  │   │                           │ │
│  │  • 标签页 UI      │   │  • 读取配置                │ │
│  │  • 条目增删改      │   │  • 渲染菜单                │ │
│  │  • 轮询任务        │   │  • 写入任务文件             │ │
│  │  • 执行脚本        │   │  • 5 种菜单分类             │ │
│  └────────┬─────────┘   └───────────┬───────────────┘ │
│           │                         │                  │
└───────────┼─────────────────────────┼──────────────────┘
            │ 写入                    │ 读取/写入
            ▼                         ▼
   ┌─────────────────────────────────────────┐
   │  扩展沙盒容器                              │
   │  ~/Library/Containers/                   │
   │    com.contextmenu.app.findersync/Data/  │
   │                                          │
   │  • ContextMenu.json（配置文件）             │
   │  • TaskQueue/（任务文件）                  │
   └─────────────────────────────────────────┘
```

**为什么不用 App Group？**  
App Group 需要在 Apple Developer 后台配置。免费开发者账号的 Provisioning Profile 不包含 App Group 权限，会导致 pluginkit 拒绝注册扩展。因此改用扩展的沙盒容器作为共享存储：主 App（非沙盒）可直接写入，扩展从自己的容器读取。

## 3. 数据模型

### 配置文件：`ContextMenu.json`

```json
{
  "version": 1,
  "items": [
    {
      "id": "uuid",
      "name": "菜单项名称",
      "script": "#!/bin/zsh\necho hello",
      "fileTypes": ["public.item"]
    }
  ],
  "newFiles": [
    {
      "id": "uuid",
      "name": "纯文本",
      "fileExtension": "txt",
      "templateContent": "",
      "isEnabled": true
    }
  ],
  "sendTo": [
    {
      "id": "uuid",
      "name": "桌面",
      "targetPath": "~/Desktop",
      "action": "copy",
      "isEnabled": true
    }
  ],
  "favorites": [
    {
      "id": "uuid",
      "name": "打开终端",
      "actionType": "terminalHere",
      "actionTarget": "",
      "isPrimaryMenu": true,
      "isEnabled": true
    }
  ]
}
```

### 常用操作类型（Favorites）

| 类型 | 说明 | 生成脚本 |
|------|------|---------|
| `newFolder` | 新建文件夹 | `mkdir -p "<目录>/新建文件夹"` |
| `copyPath` | 复制文件路径 | `echo '<路径>' \| pbcopy` |
| `terminalHere` | 终端打开 | `open -a Terminal "<目录>"` |
| `openApp` | 指定应用打开 | `open -a "<应用>" <文件>` |

### Finder 右键菜单结构

```
右键 →
  ┌─────────────────────────┐
  │ 自定义项 1               │ ← 主菜单（items[]）
  │ 自定义项 2               │
  │ 新建文件夹                │ ← 常用（isPrimaryMenu: true）
  │ 打开终端                  │
  │ 复制路径                  │
  │ 常用 ▸                   │ ← 子菜单（isPrimaryMenu: false）
  │ 新建文件 ▸                │ ← 子菜单（newFiles[]）
  │ 发送到 ▸                  │ ← 子菜单（sendTo[]）
  └─────────────────────────┘
```

## 4. 通信流程

### 菜单显示（扩展读取配置）

```
App 管理条目 → 写入 ContextMenu.json 到沙盒容器
扩展 menu(for:) 被调用 → 读取 ContextMenu.json → 构建 NSMenu
```

### 操作执行（点击 → 脚本）

```
用户点击菜单项
  → 扩展写入任务 JSON 到 TaskQueue/
  → 主 App 每 1 秒轮询 TaskQueue
  → 发现任务 → 通过 Process(/bin/zsh) 执行脚本
```

任务 JSON 格式：`{"script": "echo hello"}`

## 5. 沙盒路径解析

扩展处于沙盒环境。`NSHomeDirectory()` 返回的是沙盒容器路径：

```
NSHomeDirectory() = ~/Library/Containers/com.contextmenu.app.findersync/Data
```

从扩展中获取真实 Home 目录：

```swift
var url = URL(fileURLWithPath: NSHomeDirectory())
for _ in 0..<4 { url = url.deletingLastPathComponent() }
// url = /Users/username（真实 home）
```

## 6. 关键踩坑记录

| 问题 | 原因 | 解决 |
|------|------|------|
| 右键无菜单 | `directoryURLs = nil` 表示不监控任何目录 | 显式设置目录列表，包含 `URL(fileURLWithPath: "/")` |
| 扩展不注册 | entitlements 含 App Group 但 Profile 不支持 | 移除 App Group，用沙盒容器共享数据 |
| 菜单点击无效 | NSMenuItem.representedObject 被 Finder 丢失 | 用 `sender.title` 反向查找配置 |
| `NSWorkspace.open()` 崩溃 | 沙盒扩展不允许打开 URL | 改用文件 IPC 方式 |
| 扩展读不到配置 | 沙盒内 `NSHomeDirectory()` 返回容器路径 | 往上 4 级到真实 Home 再拼接路径 |
| Xcode 不重编译 | 增量编译缓存 | `rm -rf DerivedData` 后重编 |
| Provisioning Profile 丢失 | postBuildScript 时序问题 | 构建后手动嵌入并重新签名 |

## 7. 关键文件

| 文件 | 用途 |
|------|------|
| `project.yml` | XcodeGen 项目（App + Extension 双 target） |
| `Package.swift` | SPM 包（仅 App） |
| `Sources/ContextMenu/App/ContextMenuApp.swift` | App 入口 + 任务轮询 |
| `Sources/ContextMenu/Extensions/FinderSync/FinderSync.swift` | 扩展核心代码 |
| `Sources/ContextMenu/Extensions/FinderSync/FinderSync.entitlements` | 扩展权限 |
| `Sources/ContextMenu/Extensions/FinderSync/Info.plist` | 扩展配置 |
| `Sources/ContextMenu/ViewModels/MenuConfigStore.swift` | 配置管理 |
| `Sources/ContextMenu/Views/MainWindow.swift` | UI（5 标签页） |
| `Sources/ContextMenu/Models/MenuCategory.swift` | 数据模型 |
| `Sources/ContextMenu/Models/Localization.swift` | 中英文切换 |
| `scripts/build-release.sh` | DMG 构建脚本 |

## 8. 构建与分发

```bash
bash scripts/build-release.sh
# 输出：.build/release/ContextMenu-1.0.0.dmg
```

签名方式："Apple Development"（个人 Team）。需要 Xcode 自动签名的 Provisioning Profile。

## 9. 已知限制

- **仅限个人使用**：使用个人 Apple Development 证书签名，他人使用需自行构建
- **需手动启用扩展**：首次安装需在系统设置中手动开启 Finder 扩展
- **需重启 Finder**：启用扩展后需重启 Finder 菜单才会出现
- **无 App Group**：免费开发者账号无法配置 App Group，使用沙盒容器替代
