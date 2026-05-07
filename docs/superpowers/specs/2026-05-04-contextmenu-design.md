# ContextMenu — macOS Right-Click Menu Manager

## Overview

A native macOS app for managing Finder right-click menu items (Services / Quick Actions). Built with SwiftUI, zero command-line interaction required.

## Architecture

Three-layer: Service (filesystem I/O on `~/Library/Services/*.workflow`) → ViewModel (@MainActor state) → UI (SwiftUI list + editor).

## Key Design Decisions

- **Toggle = rename**: `.workflow.disabled` suffix hides items from macOS menu, no deep system integration needed
- **No Finder Sync**: Uses Services/Quick Actions mechanism only, no Team ID required
- **Import/Export**: JSON-based config, portable across machines
- **Validation**: `/bin/zsh -n` syntax check before saving
- **Built-in protection**: System-provided services are marked non-deletable

## Features

- List all Services with search/filter
- Enable/disable individual items (toggle switch)
- Create custom menu items (name, script, file types)
- Edit existing items
- Duplicate items
- Export all custom items as JSON
- Import items from JSON config
- Script syntax validation with error highlighting

## Error Handling

Typed errors with Chinese descriptions: name conflicts, script syntax errors, permission denied, corrupted workflows, import format errors.
