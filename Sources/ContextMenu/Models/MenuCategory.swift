import Foundation

enum MenuCategory: String, CaseIterable, Codable {
    case newFile = "newFile"
    case sendTo = "sendTo"
    case favorites = "favorites"
    case quickAction = "quickAction"
    case context = "context"

    var displayName: String {
        switch self {
        case .newFile: return L10n.newFile
        case .sendTo: return L10n.sendTo
        case .favorites: return L10n.favorites
        case .quickAction: return L10n.quickAction
        case .context: return L10n.mainMenu
        }
    }

    var iconName: String {
        switch self {
        case .newFile: return "doc.badge.plus"
        case .sendTo: return "paperplane"
        case .favorites: return "star"
        case .quickAction: return "rectangle.stack"
        case .context: return "cursorarrow.square"
        }
    }
}

// MARK: - New File Item

struct NewFileItem: Identifiable, Hashable, Codable {
    var id = UUID()
    var name: String
    var fileExtension: String
    var templateContent: String = ""
    var isEnabled: Bool = true
    var isBuiltin: Bool = false

    var fileName: String { "\(name).\(fileExtension)" }
}

// MARK: - Send To Item

enum SendToAction: String, CaseIterable, Codable {
    case copy = "copy"
    case move = "move"

    var displayName: String {
        switch self {
        case .copy: return L10n.copy
        case .move: return L10n.move
        }
    }
}

struct SendToItem: Identifiable, Hashable, Codable {
    var id = UUID()
    var name: String
    var targetPath: String
    var action: SendToAction = .copy
    var isEnabled: Bool = true
    var isBuiltin: Bool = false
}

// MARK: - Favorite Item

enum FavoriteActionType: String, CaseIterable, Codable {
    case openApp = "openApp"
    case terminalHere = "terminalHere"
    case copyPath = "copyPath"
    case newFolder = "newFolder"
}

struct FavoriteItem: Identifiable, Hashable, Codable {
    var id = UUID()
    var name: String
    var actionType: FavoriteActionType
    var actionTarget: String = ""  // app bundle ID or path
    var isPrimaryMenu: Bool = true  // show in top-level menu
    var isEnabled: Bool = true
    var isBuiltin: Bool = false
}

// MARK: - Full Config (written to App Group)

struct MenuConfig: Codable {
    var version: Int = 1
    var newFiles: [NewFileItem] = []
    var sendTo: [SendToItem] = []
    var favorites: [FavoriteItem] = []
    var contextItems: [ContextMenuItem] = []
}

struct ContextMenuItem: Codable {
    var id: String
    var name: String
    var script: String
    var fileTypes: [String]
}
