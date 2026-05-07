# ContextMenu — Finder 右键菜单管理工具（自用版）

> 中文 | [English](README.md)

一款自定义 macOS Finder 右键菜单的工具，支持 5 种操作分类。

## 功能

- **新建文件** — 在 Finder 当前目录直接创建模板文件
- **发送到** — 复制或移动文件到预设位置
- **常用** — 快捷操作：打开终端、复制路径、新建文件夹、打开应用
- **快速操作** — 经典的 Automator 工作流管理（Services 子菜单）
- **主菜单** — 自定义 Shell 脚本，直接出现在一级右键菜单

## 安装

1. 挂载 `ContextMenu-1.0.0.dmg`，将 `ContextMenu.app` 拖入 `/Applications`
2. 首次打开：**右键点击 App → 打开**（确认安全提示）
3. 启用扩展：**系统设置 → 通用 → 登录项与扩展 → Finder 扩展** → 开启 ContextMenu
4. 重启 Finder：终端执行 `killall Finder`，或按住 Option 键右键点击 Dock 上的 Finder 图标 → 重新开启

## 使用

1. 启动 ContextMenu.app
2. 选择标签页：新建文件 / 发送到 / 常用 / 快速操作 / 主菜单
3. 点击 **+** 添加条目，点击列表中条目进行编辑
4. 修改即时生效 — 在 Finder 中右键即可看到菜单

## 从源码构建

```bash
# 前置要求：Xcode、xcodegen
brew install xcodegen

# 构建 DMG
bash scripts/build-release.sh
```

## 架构

```
ContextMenu.app
├── FinderSync 扩展（读取配置 → 渲染菜单）
├── 主 App（管理条目 → 同步配置）
└── 通过扩展沙盒容器共享数据
```

数据流：App 写配置 → 扩展读取并渲染菜单 → 点击写任务 → App 轮询并执行脚本

## 系统要求

- macOS 14.0+
- Apple Silicon (arm64)

## 许可证

MIT
