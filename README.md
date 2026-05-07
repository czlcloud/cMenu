# ContextMenu — Finder Right-Click Menu Manager (Personal)

> English | [中文](README.zh.md)

A macOS app to customize Finder's right-click context menu with 5 action categories.

## Features

- **New File** — Create files from templates directly in Finder's current directory
- **Send To** — Copy or move files to preset locations
- **Favorites** — Quick actions: open Terminal, copy path, new folder, open apps
- **Quick Actions** — Classic Automator workflow management (Services submenu)
- **Main Menu** — Custom shell scripts that appear in the top-level right-click menu

## Installation

1. Mount `ContextMenu-1.0.0.dmg` and drag `ContextMenu.app` to `/Applications`
2. First launch: right-click the app → **Open** (confirm security dialog)
3. Enable the extension: **System Settings → General → Login Items & Extensions → Finder Extensions** → toggle ContextMenu ON
4. Restart Finder: `killall Finder` in Terminal, or Option+Right-click Finder Dock icon → Relaunch

## Usage

1. Launch ContextMenu.app
2. Choose a tab: New File / Send To / Favorites / Quick Actions / Main Menu
3. Click **+** to add an item, click an item in the list to edit
4. Changes take effect immediately — right-click in Finder to see the menu

## Build from Source

```bash
# Prerequisites: Xcode, xcodegen
brew install xcodegen

# Build DMG
bash scripts/build-release.sh
```

## Architecture

```
ContextMenu.app
├── FinderSync Extension (reads config → renders menu)
├── Main App (manages items → syncs config)
└── Shared via extension sandbox container
```

Data flow: App writes config → Extension reads & renders menu → Click writes task → App polls & executes script

## Requirements

- macOS 14.0+
- Apple Silicon (arm64)

## License

MIT
