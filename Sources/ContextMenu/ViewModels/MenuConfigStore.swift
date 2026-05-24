import SwiftUI

@MainActor
final class MenuConfigStore: ObservableObject {
    @Published var newFiles: [NewFileItem] = []
    @Published var sendToItems: [SendToItem] = []
    @Published var favorites: [FavoriteItem] = []
    @Published var quickActions: [ServiceItem] = []
    @Published var contextItems: [ServiceItem] = []

    private let quickActionWriter = ServiceWriter()
    private let quickActionScanner = ServiceScanner()

    static let appGroupID = "group.com.contextmenu.app"
    static let configFileName = "ContextMenu.json"

    // MARK: - Load / Save

    private var didSaveDefaults = false

    func loadAll() {
        quickActions = quickActionScanner.scanAll()
        loadMenuConfig()
        if !didSaveDefaults {
            saveMenuConfig() // persist built-in defaults for the extension
            didSaveDefaults = true
        }
    }

    private func configURL() -> URL? {
        // Use sandbox container — works without App Group provisioning
        let container = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Containers/com.contextmenu.app.findersync/Data")
        if !FileManager.default.fileExists(atPath: container.path) {
            try? FileManager.default.createDirectory(at: container, withIntermediateDirectories: true)
        }
        return container.appendingPathComponent(Self.configFileName)
    }

    private func loadMenuConfig() {
        guard let url = configURL(), let data = try? Data(contentsOf: url) else {
            setDefaults()
            return
        }

        // Check if old format first (has "items" key instead of "contextItems")
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let oldItems = json["items"] as? [[String: Any]], json["contextItems"] == nil {
            // Migrate old format - merge old context items with new defaults
            newFiles = NewFileItem.defaults
            sendToItems = SendToItem.defaults
            favorites = FavoriteItem.defaults
            contextItems = oldItems.compactMap { dict in
                guard let name = dict["name"] as? String,
                      let script = dict["script"] as? String,
                      let id = dict["id"] as? String else { return nil }
                let fts = dict["fileTypes"] as? [String] ?? []
                return ServiceItem(id: UUID(uuidString: id) ?? UUID(),
                                   bundlePath: URL(fileURLWithPath: ""),
                                   name: name, script: script,
                                   fileTypes: fts, isEnabled: true,
                                   isBuiltin: false, menuLevel: .context)
            }
            saveMenuConfig()
            return
        }

        // New format
        if let config = try? JSONDecoder().decode(MenuConfig.self, from: data) {
            newFiles = config.newFiles
            sendToItems = config.sendTo
            favorites = config.favorites
            contextItems = config.contextItems.map {
                ServiceItem(id: UUID(uuidString: $0.id) ?? UUID(),
                            bundlePath: URL(fileURLWithPath: ""),
                            name: $0.name, script: $0.script,
                            fileTypes: $0.fileTypes, isEnabled: true,
                            isBuiltin: false, menuLevel: .context)
            }
        } else {
            setDefaults()
        }
    }

    private func setDefaults() {
        newFiles = NewFileItem.defaults
        sendToItems = SendToItem.defaults
        favorites = FavoriteItem.defaults
        contextItems = []
    }

    func saveMenuConfig() {
        // Write context items as "items" (compatible with working extension)
        let items = contextItems.map { item -> [String: Any] in
            [
                "id": item.id.uuidString,
                "name": item.name,
                "script": item.script,
                "fileTypes": item.fileTypes,
            ]
        }
        let json: [String: Any] = [
            "version": 1,
            "items": items,
            "newFiles": newFiles.map { ["name": $0.name, "fileExtension": $0.fileExtension, "templateContent": $0.templateContent, "isEnabled": $0.isEnabled, "id": $0.id.uuidString] },
            "sendTo": sendToItems.map { ["name": $0.name, "targetPath": $0.targetPath, "action": $0.action.rawValue, "isEnabled": $0.isEnabled, "id": $0.id.uuidString] },
            "favorites": favorites.map { ["name": $0.name, "actionType": $0.actionType.rawValue, "actionTarget": $0.actionTarget, "isPrimaryMenu": $0.isPrimaryMenu, "isEnabled": $0.isEnabled, "id": $0.id.uuidString] },
        ]
        guard let url = configURL(),
              let data = try? JSONSerialization.data(withJSONObject: json, options: .prettyPrinted)
        else { return }
        try? data.write(to: url, options: .atomic)
    }

    // MARK: - New File CRUD

    func addNewFile(_ item: NewFileItem) { newFiles.append(item); saveMenuConfig() }
    func updateNewFile(_ item: NewFileItem) {
        if let i = newFiles.firstIndex(where: { $0.id == item.id }) { newFiles[i] = item; saveMenuConfig() }
    }
    func deleteNewFile(_ item: NewFileItem) { newFiles.removeAll { $0.id == item.id }; saveMenuConfig() }
    func toggleNewFile(_ item: NewFileItem) {
        if let i = newFiles.firstIndex(where: { $0.id == item.id }) { newFiles[i].isEnabled.toggle(); saveMenuConfig() }
    }
    func moveNewFiles(from source: IndexSet, to destination: Int) {
        newFiles.move(fromOffsets: source, toOffset: destination); saveMenuConfig()
    }

    // MARK: - Send To CRUD

    func addSendTo(_ item: SendToItem) { sendToItems.append(item); saveMenuConfig() }
    func updateSendTo(_ item: SendToItem) {
        if let i = sendToItems.firstIndex(where: { $0.id == item.id }) { sendToItems[i] = item; saveMenuConfig() }
    }
    func deleteSendTo(_ item: SendToItem) { sendToItems.removeAll { $0.id == item.id }; saveMenuConfig() }
    func toggleSendTo(_ item: SendToItem) {
        if let i = sendToItems.firstIndex(where: { $0.id == item.id }) { sendToItems[i].isEnabled.toggle(); saveMenuConfig() }
    }
    func moveSendTo(from source: IndexSet, to destination: Int) {
        sendToItems.move(fromOffsets: source, toOffset: destination); saveMenuConfig()
    }

    // MARK: - Favorite CRUD

    func addFavorite(_ item: FavoriteItem) { favorites.append(item); saveMenuConfig() }
    func updateFavorite(_ item: FavoriteItem) {
        if let i = favorites.firstIndex(where: { $0.id == item.id }) { favorites[i] = item; saveMenuConfig() }
    }
    func deleteFavorite(_ item: FavoriteItem) { favorites.removeAll { $0.id == item.id }; saveMenuConfig() }
    func toggleFavorite(_ item: FavoriteItem) {
        if let i = favorites.firstIndex(where: { $0.id == item.id }) { favorites[i].isEnabled.toggle(); saveMenuConfig() }
    }
    func moveFavorites(from source: IndexSet, to destination: Int) {
        favorites.move(fromOffsets: source, toOffset: destination); saveMenuConfig()
    }

    // MARK: - Quick Action CRUD

    func addQuickAction(name: String, script: String, fileTypes: [String]) {
        do {
            _ = try quickActionWriter.create(name: name, script: script, fileTypes: fileTypes, menuLevel: .quickAction)
            quickActions = quickActionScanner.scanAll()
        } catch { }
    }

    func updateQuickAction(_ item: ServiceItem, name: String, script: String, fileTypes: [String]) {
        do {
            try quickActionWriter.update(item, name: name, script: script, fileTypes: fileTypes)
            quickActions = quickActionScanner.scanAll()
        } catch { }
    }

    func deleteQuickAction(_ item: ServiceItem) {
        do { try quickActionWriter.delete(item); quickActions = quickActionScanner.scanAll() } catch { }
    }

    func toggleQuickAction(_ item: ServiceItem) {
        do { try quickActionWriter.toggle(item); quickActions = quickActionScanner.scanAll() } catch { }
    }
    func moveQuickActions(from source: IndexSet, to destination: Int) {
        quickActions.move(fromOffsets: source, toOffset: destination)
    }

    // MARK: - Context Menu CRUD

    func addContextItem(name: String, script: String, fileTypes: [String]) {
        let item = ServiceItem(bundlePath: URL(fileURLWithPath: ""), name: name, script: script,
                               fileTypes: fileTypes, isEnabled: true, isBuiltin: false, menuLevel: .context)
        contextItems.append(item)
        saveMenuConfig()
    }

    func updateContextItem(_ item: ServiceItem, name: String, script: String, fileTypes: [String]) {
        if let i = contextItems.firstIndex(where: { $0.id == item.id }) {
            contextItems[i].name = name
            contextItems[i].script = script
            contextItems[i].fileTypes = fileTypes
            saveMenuConfig()
        }
    }

    func deleteContextItem(_ item: ServiceItem) {
        contextItems.removeAll { $0.id == item.id }
        saveMenuConfig()
    }

    func toggleContextItem(_ item: ServiceItem) {
        if let i = contextItems.firstIndex(where: { $0.id == item.id }) {
            contextItems[i].isEnabled.toggle()
            saveMenuConfig()
        }
    }
    func moveContextItems(from source: IndexSet, to destination: Int) {
        contextItems.move(fromOffsets: source, toOffset: destination); saveMenuConfig()
    }
}

// MARK: - Defaults

extension NewFileItem {
    static let defaults: [NewFileItem] = [
        .init(name: "Plain Text", fileExtension: "txt", isBuiltin: true),
        .init(name: "Markdown", fileExtension: "md", isBuiltin: true),
        .init(name: "Shell Script", fileExtension: "sh", templateContent: "#!/bin/zsh\n\n", isBuiltin: true),
        .init(name: "Python", fileExtension: "py", isBuiltin: true),
        .init(name: "JavaScript", fileExtension: "js", isBuiltin: true),
        .init(name: "JSON", fileExtension: "json", templateContent: "{}", isBuiltin: true),
        .init(name: "CSS", fileExtension: "css", isBuiltin: true),
        .init(name: "HTML", fileExtension: "html", templateContent: "<!DOCTYPE html>\n<html lang=\"en\">\n<head><meta charset=\"UTF-8\"><title></title></head>\n<body>\n</body>\n</html>", isBuiltin: true),
    ]
}

extension SendToItem {
    static let defaults: [SendToItem] = [
        .init(name: "Desktop", targetPath: "~/Desktop", isBuiltin: true),
        .init(name: "Downloads", targetPath: "~/Downloads", isBuiltin: true),
        .init(name: "Documents", targetPath: "~/Documents", isBuiltin: true),
    ]
}

extension FavoriteItem {
    static let defaults: [FavoriteItem] = [
        .init(name: "New Folder", actionType: .newFolder, isPrimaryMenu: true, isBuiltin: true),
        .init(name: "Copy Path", actionType: .copyPath, isPrimaryMenu: true, isBuiltin: true),
        .init(name: "Open in Terminal", actionType: .terminalHere, isPrimaryMenu: true, isBuiltin: true),
    ]
}
