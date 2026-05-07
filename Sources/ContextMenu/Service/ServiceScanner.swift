import Foundation

class ServiceScanner {

    private let servicesDir: URL

    init(servicesDir: URL? = nil) {
        self.servicesDir = servicesDir ?? FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Services")
    }

    // MARK: - Scan

    func scanAll() -> [ServiceItem] {
        var items = scanQuickActions()
        items += scanContextItems()
        return items.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func scanQuickActions() -> [ServiceItem] {
        guard let contents = try? FileManager.default.contentsOfDirectory(
            at: servicesDir,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: .skipsHiddenFiles
        ) else { return [] }

        var items: [ServiceItem] = []
        for url in contents {
            let name = url.lastPathComponent
            let isDisabled = name.hasSuffix(".disabled")
            let workflowURL: URL

            if isDisabled {
                let baseName = String(name.dropLast(".disabled".count))
                workflowURL = url
                guard baseName.hasSuffix(".workflow") else { continue }
            } else {
                guard name.hasSuffix(".workflow") else { continue }
                workflowURL = url
            }

            if let item = parseWorkflow(at: workflowURL, isEnabled: !isDisabled) {
                items.append(item)
            }
        }
        return items
    }

    private func scanContextItems() -> [ServiceItem] {
        guard let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: ServiceWriter.appGroupID
        ) else { return [] }
        let configURL = groupURL.appendingPathComponent(ServiceWriter.contextConfigFileName)
        guard let data = try? Data(contentsOf: configURL),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawItems = json["items"] as? [[String: Any]] else { return [] }

        return rawItems.compactMap { dict -> ServiceItem? in
            guard let idStr = dict["id"] as? String,
                  let id = UUID(uuidString: idStr),
                  let name = dict["name"] as? String,
                  let script = dict["script"] as? String else { return nil }
            let fileTypes = dict["fileTypes"] as? [String] ?? []
            return ServiceItem(
                id: id,
                bundlePath: URL(fileURLWithPath: ""),
                name: name,
                script: script,
                fileTypes: fileTypes,
                isEnabled: true,
                isBuiltin: false,
                menuLevel: .context
            )
        }
    }

    func parseWorkflow(at url: URL, isEnabled: Bool) -> ServiceItem? {
        let plistURL = url.appendingPathComponent("Contents/document.wflow")
        guard let data = try? Data(contentsOf: plistURL),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let actions = plist["actions"] as? [[String: Any]],
              let firstAction = actions.first else {
            return nil
        }

        // New format: actions[0].action.ActionParameters.COMMAND_STRING
        let script: String?
        if let action = firstAction["action"] as? [String: Any],
           let params = action["ActionParameters"] as? [String: Any] {
            script = params["COMMAND_STRING"] as? String
        }
        // Old format: actions[0].parameters.COMMAND_STRING
        else if let params = firstAction["parameters"] as? [String: Any] {
            script = params["COMMAND_STRING"] as? String
        } else {
            script = nil
        }

        guard let script else { return nil }

        let name = displayName(from: url, plist: plist)
        let fileTypes = parseFileTypes(from: url)
        let isBuiltin = url.path.contains("/System/Library/")

        return ServiceItem(
            bundlePath: url,
            name: name,
            script: script.trimmingCharacters(in: .whitespacesAndNewlines),
            fileTypes: fileTypes,
            isEnabled: isEnabled,
            isBuiltin: isBuiltin
        )
    }

    // MARK: - Validation

    func validateScript(_ script: String) -> String? {
        guard !script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return "Script is empty"
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-n"]
        let inputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardInput = inputPipe
        process.standardError = errorPipe

        do {
            try process.run()
            if let data = script.data(using: .utf8) {
                try inputPipe.fileHandleForWriting.write(contentsOf: data)
            }
            inputPipe.fileHandleForWriting.closeFile()
            process.waitUntilExit()

            if process.terminationStatus != 0 {
                let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                return String(data: errorData, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: "/dev/fd/", with: "line ")
            }
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    // MARK: - Helpers

    private func displayName(from url: URL, plist: [String: Any]) -> String {
        // Try NSServices > NSMenuItem > default
        let infoURL = url.appendingPathComponent("Contents/Info.plist")
        if let infoData = try? Data(contentsOf: infoURL),
           let infoPlist = try? PropertyListSerialization.propertyList(from: infoData, format: nil) as? [String: Any],
           let services = infoPlist["NSServices"] as? [[String: Any]],
           let first = services.first,
           let menuItem = first["NSMenuItem"] as? [String: Any],
           let defaultName = menuItem["default"] as? String {
            return defaultName
        }

        // Fallback: filename without .workflow
        var name = url.lastPathComponent
        if name.hasSuffix(".workflow.disabled") {
            name = String(name.dropLast(".workflow.disabled".count))
        } else if name.hasSuffix(".workflow") {
            name = String(name.dropLast(".workflow".count))
        }
        return name
    }

    private func parseFileTypes(from url: URL) -> [String] {
        let infoURL = url.appendingPathComponent("Contents/Info.plist")
        guard let data = try? Data(contentsOf: infoURL),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let services = plist["NSServices"] as? [[String: Any]],
              let first = services.first,
              let types = first["NSSendFileTypes"] as? [String] else {
            return []
        }
        return types
    }
}
