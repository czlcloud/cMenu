import Foundation

enum MenuLevel: String, CaseIterable, Codable {
    case quickAction = "quickAction"
    case context = "context"

    var displayName: String {
        switch self {
        case .quickAction: return "Quick Action"
        case .context: return "Context Menu"
        }
    }

    var iconName: String {
        switch self {
        case .quickAction: return "rectangle.stack"
        case .context: return "cursorarrow.square"
        }
    }
}

struct ServiceItem: Identifiable, Hashable, Codable {
    var id = UUID()
    var bundlePath: URL = URL(fileURLWithPath: "")
    var name: String = ""
    var script: String = ""
    var fileTypes: [String] = []
    var isEnabled: Bool = true
    var isBuiltin: Bool = false
    var menuLevel: MenuLevel = .quickAction

    // Non-Codable initializer
    init(id: UUID = UUID(), bundlePath: URL, name: String, script: String, fileTypes: [String], isEnabled: Bool, isBuiltin: Bool, menuLevel: MenuLevel = .quickAction) {
        self.id = id
        self.bundlePath = bundlePath
        self.name = name
        self.script = script
        self.fileTypes = fileTypes
        self.isEnabled = isEnabled
        self.isBuiltin = isBuiltin
        self.menuLevel = menuLevel
    }

    var fileTypeDisplay: String {
        if fileTypes.isEmpty { return L10n.fileTypeAll }
        return fileTypes.compactMap { L10n.fileTypeName($0) }.joined(separator: ", ")
    }

    // Exportable config (portable, no bundlePath)
    struct ExportConfig: Codable {
        var name: String
        var script: String
        var fileTypes: [String]
        var menuLevel: MenuLevel
    }

    var exportConfig: ExportConfig {
        ExportConfig(name: name, script: script, fileTypes: fileTypes, menuLevel: menuLevel)
    }
}
