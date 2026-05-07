import Foundation

enum ServiceError: LocalizedError {
    case nameEmpty
    case nameExists(String)
    case scriptEmpty
    case scriptSyntaxError(String)
    case filePermissionDenied(URL)
    case workflowCorrupted(URL)
    case importFormatInvalid
    case builtinCannotDelete(String)

    var errorDescription: String? {
        switch self {
        case .nameEmpty: "Name cannot be empty"
        case .nameExists(let n): "\"\(n)\" already exists"
        case .scriptEmpty: "Script cannot be empty"
        case .scriptSyntaxError(let msg): "Script syntax error: \(msg)"
        case .filePermissionDenied(let url): "No permission to access \(url.lastPathComponent)"
        case .workflowCorrupted(let url): "Workflow file corrupted: \(url.lastPathComponent)"
        case .importFormatInvalid: "Import file format is invalid"
        case .builtinCannotDelete(let n): "\"\(n)\" is a built-in item and cannot be deleted"
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .nameEmpty: "Enter a name for the menu item"
        case .nameExists: "Choose a different name"
        case .scriptEmpty: "Enter a shell script to run"
        case .scriptSyntaxError: "Fix the syntax error and try again"
        case .filePermissionDenied: "Grant Full Disk Access in System Settings"
        case .workflowCorrupted: "Try removing and recreating this item"
        case .importFormatInvalid: "Use a valid ContextMenu export file (.json)"
        case .builtinCannotDelete: "You can disable it instead"
        }
    }
}
