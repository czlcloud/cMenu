# ContextMenu — Design Document

> English | [中文](DESIGN.zh.md)

## 1. Overview

ContextMenu is a macOS application that customizes the Finder right-click context menu through a FinderSync Extension. Users can add custom shell scripts, file templates, folder shortcuts, and quick actions — all managed through a tabbed UI.

## 2. Architecture

```
┌──────────────────────────────────────────────────────┐
│                   ContextMenu.app                     │
│                                                      │
│  ┌─────────────────┐   ┌───────────────────────────┐ │
│  │   Main App       │   │  FinderSync Extension     │ │
│  │   (Not Sandboxed) │   │  (Sandboxed)              │ │
│  │                  │   │                           │ │
│  │  • Tab UI        │   │  • Reads config           │ │
│  │  • CRUD items    │   │  • Renders menu           │ │
│  │  • Polls tasks   │   │  • Writes task files      │ │
│  │  • Executes scripts│ │  • 5 menu categories       │ │
│  └────────┬─────────┘   └───────────┬───────────────┘ │
│           │                         │                  │
└───────────┼─────────────────────────┼──────────────────┘
            │ write                    │ read/write
            ▼                         ▼
   ┌─────────────────────────────────────────┐
   │  Extension Sandbox Container             │
   │  ~/Library/Containers/                   │
   │    com.contextmenu.app.findersync/Data/  │
   │                                          │
   │  • ContextMenu.json (config)             │
   │  • TaskQueue/ (task files)               │
   └─────────────────────────────────────────┘
```

**Why not App Group?**  
App Group requires provisioning in the Apple Developer Portal. Without a paid developer account, the provisioning profile won't include the App Group entitlement, causing pluginkit to reject the extension. Instead, we use the extension's sandbox container as shared storage. The main app (non-sandboxed) can freely write there, and the extension reads from its own container.

## 3. Data Model

### Config File: `ContextMenu.json`

```json
{
  "version": 1,
  "items": [
    {
      "id": "uuid",
      "name": "Menu Item Name",
      "script": "#!/bin/zsh\necho hello",
      "fileTypes": ["public.item"]
    }
  ],
  "newFiles": [
    {
      "id": "uuid",
      "name": "Plain Text",
      "fileExtension": "txt",
      "templateContent": "",
      "isEnabled": true
    }
  ],
  "sendTo": [
    {
      "id": "uuid",
      "name": "Desktop",
      "targetPath": "~/Desktop",
      "action": "copy",
      "isEnabled": true
    }
  ],
  "favorites": [
    {
      "id": "uuid",
      "name": "Open in Terminal",
      "actionType": "terminalHere",
      "actionTarget": "",
      "isPrimaryMenu": true,
      "isEnabled": true
    }
  ]
}
```

### Action Types (Favorites)

| Type | Description | Script Generated |
|------|-------------|-----------------|
| `newFolder` | Create new folder | `mkdir -p "<dir>/New Folder"` |
| `copyPath` | Copy file paths | `echo '<paths>' \| pbcopy` |
| `terminalHere` | Open Terminal at path | `open -a Terminal "<dir>"` |
| `openApp` | Open with app | `open -a "<app>" <files>` |

### Menu Structure in Finder

```
Right-click →
  ┌─────────────────────────┐
  │ Custom Item 1           │ ← Main Menu (items[])
  │ Custom Item 2           │
  │ New Folder              │ ← Favorites (isPrimaryMenu: true)
  │ Open in Terminal        │
  │ Copy Path               │
  │ Favorites ▸             │ ← Submenu (isPrimaryMenu: false)
  │ New File ▸              │ ← Submenu (newFiles[])
  │ Send To ▸               │ ← Submenu (sendTo[])
  └─────────────────────────┘
```

## 4. Communication Flow

### Menu Display (Extension reads config)

```
App manages items → writes ContextMenu.json to sandbox container
Extension menu(for:) called → reads ContextMenu.json → builds NSMenu
```

### Action Execution (Click → Script)

```
User clicks menu item
  → Extension writes task JSON to TaskQueue/
  → Main app polls TaskQueue every 1 second
  → Finds task → executes script via Process(/bin/zsh)
```

Task JSON format: `{"script": "echo hello"}`

## 5. Sandbox Path Resolution

The extension is sandboxed. `NSHomeDirectory()` returns the sandbox container path:

```
NSHomeDirectory() = ~/Library/Containers/com.contextmenu.app.findersync/Data
```

To access the real home directory from the extension:

```swift
var url = URL(fileURLWithPath: NSHomeDirectory())
for _ in 0..<4 { url = url.deletingLastPathComponent() }
// url = /Users/username (real home)
```

## 6. Key Files

| File | Purpose |
|------|---------|
| `project.yml` | XcodeGen project (app + extension targets) |
| `Package.swift` | SPM package (app only) |
| `Sources/ContextMenu/App/ContextMenuApp.swift` | App delegate + task watcher |
| `Sources/ContextMenu/App/ContextMenu.entitlements` | App entitlements |
| `Sources/ContextMenu/Extensions/FinderSync/FinderSync.swift` | Extension core |
| `Sources/ContextMenu/Extensions/FinderSync/FinderSync.entitlements` | Extension entitlements |
| `Sources/ContextMenu/Extensions/FinderSync/Info.plist` | Extension config |
| `Sources/ContextMenu/ViewModels/MenuConfigStore.swift` | Config CRUD |
| `Sources/ContextMenu/Views/MainWindow.swift` | UI (5 tabs) |
| `Sources/ContextMenu/Models/MenuCategory.swift` | Data models |
| `Sources/ContextMenu/Models/Localization.swift` | i18n (zh/en) |
| `scripts/build-release.sh` | DMG build script |

## 7. Build & Distribution

```bash
bash scripts/build-release.sh
# Output: .build/release/ContextMenu-1.0.0.dmg
```

Signing: "Apple Development" (personal team). Requires provisioning profile from Xcode automatic signing.

## 8. Known Limitations

- **Single user only**: Signed with personal Apple Development certificate, not distributable to others without rebuilding.
- **Manual extension enable**: User must enable the extension in System Settings on first launch.
- **Finder restart required**: After enabling the extension, Finder must be restarted for the menu to appear.
- **No App Group**: Without paid developer account, App Group cannot be provisioned. Uses sandbox container as workaround.
