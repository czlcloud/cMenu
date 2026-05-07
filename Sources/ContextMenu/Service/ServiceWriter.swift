import Foundation

class ServiceWriter {

    private let servicesDir: URL
    private let scanner: ServiceScanner
    static let appGroupID = "group.com.contextmenu.app"
    static let contextConfigFileName = "ContextMenu.json"

    init(servicesDir: URL? = nil) {
        self.servicesDir = servicesDir ?? FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Services")
        self.scanner = ServiceScanner(servicesDir: self.servicesDir)
    }

    // MARK: - CRUD

    func create(name: String, script: String, fileTypes: [String], menuLevel: MenuLevel = .quickAction) throws -> ServiceItem {
        try validate(name: name, script: script)

        let bundleURL: URL
        if menuLevel == .quickAction {
            let bundleName = sanitizeFileName(name) + ".workflow"
            bundleURL = servicesDir.appendingPathComponent(bundleName)
            try writeWorkflow(at: bundleURL, name: name, script: script, fileTypes: fileTypes)
            flushServices()
            enablePresentationModes(for: name, message: "runWorkflowAsService")
        } else {
            // Context menu items don't need a workflow bundle
            bundleURL = URL(fileURLWithPath: "")
        }

        return ServiceItem(
            bundlePath: bundleURL,
            name: name,
            script: script,
            fileTypes: fileTypes,
            isEnabled: true,
            isBuiltin: false,
            menuLevel: menuLevel
        )
    }

    func update(_ item: ServiceItem, name: String, script: String, fileTypes: [String], menuLevel: MenuLevel? = nil) throws {
        guard !item.isBuiltin else { throw ServiceError.builtinCannotDelete(item.name) }
        let newLevel = menuLevel ?? item.menuLevel

        // Handle level migration: delete old bundle if switching away from quickAction
        if item.menuLevel == .quickAction && newLevel == .quickAction {
            if name != item.name {
                try validate(name: name, script: script)
            }
            if name != item.name {
                try deleteBundle(item.bundlePath)
                disablePresentationModes(for: item.name, message: "runWorkflowAsService")
            }
            let bundleName = sanitizeFileName(name) + (item.isEnabled ? ".workflow" : ".workflow.disabled")
            let bundleURL = servicesDir.appendingPathComponent(bundleName)
            try writeWorkflow(at: bundleURL, name: name, script: script, fileTypes: fileTypes)
            if item.isEnabled {
                flushServices()
                enablePresentationModes(for: name, message: "runWorkflowAsService")
            }
        } else if item.menuLevel == .quickAction && newLevel == .context {
            // Migrating from quickAction to context: delete old workflow
            try? deleteBundle(item.bundlePath)
            disablePresentationModes(for: item.name, message: "runWorkflowAsService")
            if name != item.name { try validate(name: name, script: script) }
        } else {
            // context → context or context → quickAction
            if name != item.name { try validate(name: name, script: script) }
            if newLevel == .quickAction {
                let bundleName = sanitizeFileName(name) + ".workflow"
                let bundleURL = servicesDir.appendingPathComponent(bundleName)
                try writeWorkflow(at: bundleURL, name: name, script: script, fileTypes: fileTypes)
                flushServices()
                enablePresentationModes(for: name, message: "runWorkflowAsService")
            }
        }
    }

    func delete(_ item: ServiceItem) throws {
        guard !item.isBuiltin else { throw ServiceError.builtinCannotDelete(item.name) }
        if item.menuLevel == .quickAction {
            try deleteBundle(item.bundlePath)
            disablePresentationModes(for: item.name, message: "runWorkflowAsService")
        }
        // Context items have no bundle to clean up
    }

    func toggle(_ item: ServiceItem) throws {
        if item.menuLevel == .quickAction {
            let newName: String
            if item.isEnabled {
                newName = item.bundlePath.lastPathComponent + ".disabled"
            } else {
                let base = item.bundlePath.lastPathComponent
                if base.hasSuffix(".disabled") {
                    newName = String(base.dropLast(".disabled".count))
                } else {
                    newName = base
                }
            }
            let newURL = item.bundlePath.deletingLastPathComponent().appendingPathComponent(newName)
            try FileManager.default.moveItem(at: item.bundlePath, to: newURL)
            flushServices()
        }
    }

    func duplicate(_ item: ServiceItem) throws -> ServiceItem {
        let newName = "\(item.name) Copy"
        var uniqueName = newName
        var count = 2
        if item.menuLevel == .quickAction {
            while (try? FileManager.default.contentsOfDirectory(atPath: servicesDir.path))?
                .contains("\(sanitizeFileName(uniqueName)).workflow") == true
                || (try? FileManager.default.contentsOfDirectory(atPath: servicesDir.path))?
                .contains("\(sanitizeFileName(uniqueName)).workflow.disabled") == true
            {
                uniqueName = "\(item.name) Copy \(count)"
                count += 1
            }
        }
        return try create(name: uniqueName, script: item.script, fileTypes: item.fileTypes, menuLevel: item.menuLevel)
    }

    // MARK: - Context Menu Config Sync

    func syncContextMenuConfig(_ items: [ServiceItem]) {
        let contextItems = items.filter { $0.menuLevel == .context && $0.isEnabled }
        let configs = contextItems.map { item -> [String: Any] in
            [
                "id": item.id.uuidString,
                "name": item.name,
                "script": item.script,
                "fileTypes": item.fileTypes,
            ]
        }
        let json: [String: Any] = ["version": 1, "items": configs]
        guard let data = try? JSONSerialization.data(withJSONObject: json, options: .prettyPrinted),
              let dir = contextConfigDir() else { return }
        try? data.write(to: dir.appendingPathComponent(Self.contextConfigFileName), options: .atomic)
    }

    private func contextConfigDir() -> URL? {
        guard let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Self.appGroupID
        ) else { return nil }
        try? FileManager.default.createDirectory(at: groupURL, withIntermediateDirectories: true)
        return groupURL
    }

    // MARK: - Import/Export

    func exportAll(_ items: [ServiceItem]) throws -> Data {
        let configs = items
            .filter { !$0.isBuiltin }
            .map { $0.exportConfig }
        return try JSONEncoder().encode(configs)
    }

    func importFrom(_ data: Data, overwrite: Bool = false) throws -> [ServiceItem] {
        let configs: [ServiceItem.ExportConfig]
        do {
            configs = try JSONDecoder().decode([ServiceItem.ExportConfig].self, from: data)
        } catch {
            throw ServiceError.importFormatInvalid
        }

        var imported: [ServiceItem] = []
        for config in configs {
            let bundleName = sanitizeFileName(config.name) + ".workflow"
            let bundleURL = servicesDir.appendingPathComponent(bundleName)
            let disabledURL = servicesDir.appendingPathComponent(bundleName + ".disabled")

            if FileManager.default.fileExists(atPath: bundleURL.path)
                || FileManager.default.fileExists(atPath: disabledURL.path) {
                if overwrite {
                    try? FileManager.default.removeItem(at: bundleURL)
                    try? FileManager.default.removeItem(at: disabledURL)
                } else {
                    continue
                }
            }
            let item = try create(name: config.name, script: config.script, fileTypes: config.fileTypes, menuLevel: config.menuLevel)
            imported.append(item)
        }
        return imported
    }

    // MARK: - Private

    private func validate(name: String, script: String, excluding: URL? = nil) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ServiceError.nameEmpty
        }

        let bundleName = sanitizeFileName(name) + ".workflow"
        let bundleURL = servicesDir.appendingPathComponent(bundleName)
        let disabledURL = servicesDir.appendingPathComponent(bundleName + ".disabled")
        if FileManager.default.fileExists(atPath: bundleURL.path) && bundleURL != excluding {
            throw ServiceError.nameExists(name)
        }
        if FileManager.default.fileExists(atPath: disabledURL.path) && disabledURL != excluding {
            throw ServiceError.nameExists(name)
        }

        guard !script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ServiceError.scriptEmpty
        }
        if let error = scanner.validateScript(script) {
            throw ServiceError.scriptSyntaxError(error)
        }
    }

    private func writeWorkflow(at url: URL, name: String, script: String, fileTypes: [String]) throws {
        let contentsDir = url.appendingPathComponent("Contents")
        try FileManager.default.createDirectory(at: contentsDir, withIntermediateDirectories: true)

        let wflow: [String: Any] = [
            "AMApplicationBuild": "521.1",
            "AMApplicationVersion": "2.10",
            "AMDocumentVersion": "2",
            "actions": [[
                "action": [
                    "ActionBundlePath": "/System/Library/Automator/Run Shell Script.action",
                    "ActionName": "Run Shell Script",
                    "ActionParameters": [
                        "CheckedForUserDefaultShell": false,
                        "COMMAND_STRING": script,
                        "inputMethod": 1,
                        "shell": "/bin/zsh",
                        "source": "",
                    ] as [String: Any],
                    "AMAccepts": [
                        "Container": "List",
                        "Optional": true,
                        "Types": ["com.apple.cocoa.string"],
                    ],
                    "AMActionVersion": "2.0.3",
                    "AMApplication": ["Automator"],
                    "AMParameterProperties": [
                        "COMMAND_STRING": [:],
                        "CheckedForUserDefaultShell": [:],
                        "source": [:],
                        "shell": [:],
                        "inputMethod": [:],
                    ],
                    "AMProvides": [
                        "Container": "List",
                        "Types": ["com.apple.cocoa.string"],
                    ],
                    "arguments": [
                        "0": [
                            "default value": 0,
                            "name": "inputMethod",
                            "required": "0",
                            "type": "0",
                            "uuid": "0",
                        ],
                        "1": [
                            "default value": false,
                            "name": "CheckedForUserDefaultShell",
                            "required": "0",
                            "type": "0",
                            "uuid": "1",
                        ],
                        "2": [
                            "default value": "",
                            "name": "source",
                            "required": "0",
                            "type": "0",
                            "uuid": "2",
                        ],
                        "3": [
                            "default value": "",
                            "name": "COMMAND_STRING",
                            "required": "0",
                            "type": "0",
                            "uuid": "3",
                        ],
                        "4": [
                            "default value": "/bin/zsh",
                            "name": "shell",
                            "required": "0",
                            "type": "0",
                            "uuid": "4",
                        ],
                    ],
                    "BundleIdentifier": "com.apple.RunShellScript",
                    "CFBundleVersion": "2.0.3",
                    "CanShowSelectedItemsWhenRun": false,
                    "CanShowWhenRun": true,
                    "Category": ["AMCategoryUtilities"],
                    "Class Name": "RunShellScriptAction",
                    "InputUUID": UUID().uuidString,
                    "Keywords": ["Shell", "Script", "Unix"],
                    "OutputUUID": UUID().uuidString,
                    "UUID": UUID().uuidString,
                    "UnlocalizedApplications": ["Automator"],
                    "isViewVisible": true,
                    "location": "448.000000:305.000000",
                    "nibPath": "/System/Library/Automator/Run Shell Script.action/Contents/Resources/Base.lproj/main.nib",
                ] as [String: Any],
                "isViewVisible": true,
            ]],
            "connectors": [:],
            "workflowMetaData": [
                "applicationBundleID": "com.apple.finder",
                "applicationPath": "/System/Library/CoreServices/Finder.app",
                "applicationPaths": ["/System/Library/CoreServices/Finder.app"],
                "applicationBundleIDsByPath": [
                    "/System/Library/CoreServices/Finder.app": "com.apple.finder",
                ],
                "inputTypeIdentifier": "com.apple.Automator.fileSystemObject",
                "outputTypeIdentifier": "com.apple.Automator.nothing",
                "presentationMode": 15,
                "processesInput": false,
                "serviceApplicationBundleID": "com.apple.finder",
                "serviceApplicationPath": "/System/Library/CoreServices/Finder.app",
                "serviceInputTypeIdentifier": "com.apple.Automator.fileSystemObject",
                "serviceOutputTypeIdentifier": "com.apple.Automator.nothing",
                "serviceProcessesInput": false,
                "systemImageName": "NSTouchBarFolder",
                "useAutomaticInputType": false,
                "workflowTypeIdentifier": "com.apple.Automator.servicesMenu",
            ],
        ]

        let wflowData = try PropertyListSerialization.data(fromPropertyList: wflow, format: .xml, options: 0)
        try wflowData.write(to: contentsDir.appendingPathComponent("document.wflow"))

        let infoPlist: [String: Any] = [
            "NSServices": [[
                "NSBackgroundColorName": "background",
                "NSIconName": "NSTouchBarFolder",
                "NSMenuItem": ["default": name],
                "NSMessage": "runWorkflowAsService",
                "NSRequiredContext": ["NSApplicationIdentifier": "com.apple.finder"],
                "NSSendFileTypes": fileTypes.isEmpty ? ["public.item"] : fileTypes,
            ]],
        ]

        let infoData = try PropertyListSerialization.data(fromPropertyList: infoPlist, format: .xml, options: 0)
        try infoData.write(to: contentsDir.appendingPathComponent("Info.plist"))

        // QuickLook thumbnail — macOS uses this to recognize Finder extensions
        let quickLookDir = contentsDir.appendingPathComponent("QuickLook")
        try FileManager.default.createDirectory(at: quickLookDir, withIntermediateDirectories: true)
        try makeThumbnailPNG().write(to: quickLookDir.appendingPathComponent("Thumbnail.png"))
    }

    private func deleteBundle(_ url: URL) throws {
        try FileManager.default.removeItem(at: url)
        flushServices()
    }

    private func flushServices() {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/System/Library/CoreServices/pbs")
        process.arguments = ["-flush"]
        try? process.run()
        process.waitUntilExit()
    }

    // MARK: - Presentation modes (Finder Extension auto-enable)

    private func enablePresentationModes(for name: String, message: String) {
        let key = "(null) - \(name) - \(message)"
        let modes: [String: Any] = [
            "presentation_modes": [
                "ContextMenu": true,
                "FinderPreview": true,
                "ServicesMenu": true,
                "TouchBar": true,
            ],
        ]

        var status = UserDefaults.standard.persistentDomain(forName: "pbs") ?? [:]
        var servicesStatus = status["NSServicesStatus"] as? [String: Any] ?? [:]
        servicesStatus[key] = modes
        status["NSServicesStatus"] = servicesStatus
        UserDefaults.standard.setPersistentDomain(status, forName: "pbs")
    }

    private func disablePresentationModes(for name: String, message: String) {
        let key = "(null) - \(name) - \(message)"
        var status = UserDefaults.standard.persistentDomain(forName: "pbs") ?? [:]
        if var servicesStatus = status["NSServicesStatus"] as? [String: Any] {
            servicesStatus.removeValue(forKey: key)
            status["NSServicesStatus"] = servicesStatus
            UserDefaults.standard.setPersistentDomain(status, forName: "pbs")
        }
    }

    private func sanitizeFileName(_ name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/:\\?%*|\"<>")
        return name.components(separatedBy: invalid).joined(separator: "-")
            .replacingOccurrences(of: " ", with: "-")
    }

    /// Minimal valid 1×1 pixel PNG for QuickLook thumbnail
    private func makeThumbnailPNG() -> Data {
        // 1×1 gray pixel, valid PNG
        let bytes: [UInt8] = [
            0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
            0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, // IHDR length + tag
            0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, // 1×1
            0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53, // RGB, no alpha + CRC
            0xDE, 0x00, 0x00, 0x00, 0x13, 0x49, 0x44, 0x41, // end IHDR, start IDAT
            0x54, 0x78, 0xDA, 0x63, 0x60, 0x60, 0x60, 0x00, // zlib header
            0x00, 0x00, 0x04, 0x00, 0x01, 0x27, 0x34, 0x04, // compressed data
            0x11, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, // end IDAT, start IEND
            0x44, 0xAE, 0x42, 0x60, 0x82,                     // IEND + CRC
        ]
        return Data(bytes)
    }
}
