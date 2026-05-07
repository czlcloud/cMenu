# ContextMenu — Implementation Plan

> **Goal:** Build a SwiftUI app to manage ~/Library/Services/*.workflow items

**Architecture:** Service Layer (scan/parse/write .workflow files) → ViewModel (@MainActor) → SwiftUI views

**Tech Stack:** Swift 5.9, SwiftUI, SPM

**File Structure:**
```
Sources/ContextMenu/
├── App/ContextMenuApp.swift
├── Models/ServiceItem.swift + ServiceError.swift
├── Service/ServiceScanner.swift + ServiceWriter.swift
├── ViewModels/ServiceManager.swift + EditViewModel.swift
└── Views/MainWindow.swift + ServiceListView.swift + EditSheet.swift + ImportExportView.swift
Tests/ContextMenuTests/
├── ServiceScannerTests.swift + ServiceWriterTests.swift
```

**Build order:** Models → Service → ViewModels → Views → App → Tests
