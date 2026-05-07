import SwiftUI

@MainActor
final class ServiceManager: ObservableObject {
    @Published var items: [ServiceItem] = []
    @Published var selectedItem: ServiceItem?
    @Published var searchText: String = ""
    @Published var errorMessage: String?
    @Published var showError = false

    private let scanner = ServiceScanner()
    private let writer = ServiceWriter()

    var filteredItems: [ServiceItem] {
        if searchText.isEmpty { return items }
        return items.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.script.localizedCaseInsensitiveContains(searchText)
        }
    }

    func refresh() {
        items = scanner.scanAll()
        syncContext()
    }

    func toggle(_ item: ServiceItem) {
        do {
            try writer.toggle(item)
            refresh()
        } catch {
            show(error)
        }
    }

    func delete(_ item: ServiceItem) {
        do {
            try writer.delete(item)
            if item.menuLevel == .context {
                items.removeAll { $0.id == item.id }
                writer.syncContextMenuConfig(items)
            }
            refresh()
            if selectedItem?.id == item.id { selectedItem = nil }
        } catch {
            show(error)
        }
    }

    func create(name: String, script: String, fileTypes: [String], menuLevel: MenuLevel = .quickAction) {
        do {
            let item = try writer.create(name: name, script: script, fileTypes: fileTypes, menuLevel: menuLevel)
            if menuLevel == .context {
                // For context items: add to items list immediately, then sync to JSON
                items.append(item)
                writer.syncContextMenuConfig(items)
            }
            refresh()
        } catch {
            show(error)
        }
    }

    func update(_ item: ServiceItem, name: String, script: String, fileTypes: [String], menuLevel: MenuLevel? = nil) {
        do {
            try writer.update(item, name: name, script: script, fileTypes: fileTypes, menuLevel: menuLevel)
            let newLevel = menuLevel ?? item.menuLevel
            if newLevel == .context || item.menuLevel == .context {
                // For context items: sync immediately so the JSON is up-to-date
                if let idx = items.firstIndex(where: { $0.id == item.id }) {
                    var updated = items[idx]
                    updated.name = name
                    updated.script = script
                    updated.fileTypes = fileTypes
                    updated.menuLevel = newLevel
                    if newLevel == .context {
                        items[idx] = updated
                    } else {
                        items.remove(at: idx)
                    }
                }
                writer.syncContextMenuConfig(items)
            }
            refresh()
        } catch {
            show(error)
        }
    }

    func duplicate(_ item: ServiceItem) {
        do {
            _ = try writer.duplicate(item)
            refresh()
        } catch {
            show(error)
        }
    }

    private func syncContext() {
        writer.syncContextMenuConfig(items)
    }

    func exportAll() -> Data? {
        do {
            return try writer.exportAll(items)
        } catch {
            show(error)
            return nil
        }
    }

    func importFrom(_ data: Data) {
        do {
            _ = try writer.importFrom(data)
            refresh()
        } catch {
            show(error)
        }
    }

    func validateScript(_ script: String) -> String? {
        scanner.validateScript(script)
    }

    private func show(_ error: Error) {
        errorMessage = error.localizedDescription
        showError = true
    }
}
