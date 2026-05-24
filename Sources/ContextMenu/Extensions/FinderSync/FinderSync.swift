import FinderSync
import Cocoa

final class FinderSyncExtension: FIFinderSync {

    override init() {
        super.init()
        let home = URL(fileURLWithPath: realHome())
        let dataDir = URL(fileURLWithPath: NSHomeDirectory())
        FIFinderSyncController.default().directoryURLs = [
            dataDir,
            home,
            home.appendingPathComponent("Desktop"),
            home.appendingPathComponent("Documents"),
            home.appendingPathComponent("Downloads"),
            home.appendingPathComponent("Movies"),
            home.appendingPathComponent("Music"),
            home.appendingPathComponent("Pictures"),
        ]
    }

    override var toolbarItemName: String { "ContextMenu" }
    override var toolbarItemToolTip: String { "Custom right-click actions" }
    override var toolbarItemImage: NSImage {
        NSImage(systemSymbolName: "contextualmenu.and.cursorarrow", accessibilityDescription: "ContextMenu")
            ?? NSImage(named: NSImage.Name("NSApplicationIcon"))!
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        guard let selected = FIFinderSyncController.default().selectedItemURLs(),
              !selected.isEmpty else { return nil }

        let menu = NSMenu(title: "ContextMenu")
        let configs = loadConfig()

        // Main Menu (items)
        let items = configs["items"] as? [[String: Any]] ?? []
        for item in items {
            guard let name = item["name"] as? String else { continue }
            let fts = item["fileTypes"] as? [String] ?? []
            if !fts.isEmpty, !fts.contains("public.item"), !hasMatch(selected, types: fts) { continue }
            let mi = NSMenuItem(title: name, action: #selector(runItem(_:)), keyEquivalent: "")
            mi.target = self
            menu.addItem(mi)
        }

        // Favorites
        let favs = configs["favorites"] as? [[String: Any]] ?? []
        let primary = favs.filter { ($0["isPrimaryMenu"] as? Bool ?? false) && ($0["isEnabled"] as? Bool ?? true) }
        let subFavs = favs.filter { !($0["isPrimaryMenu"] as? Bool ?? false) && ($0["isEnabled"] as? Bool ?? true) }
        if !primary.isEmpty {
            for f in primary {
                guard let name = f["name"] as? String else { continue }
                let mi = NSMenuItem(title: name, action: #selector(runFavorite(_:)), keyEquivalent: "")
                mi.target = self
                menu.addItem(mi)
            }
        }
        if !subFavs.isEmpty {
            let sm = NSMenu(title: "Favorites")
            for f in subFavs {
                guard let name = f["name"] as? String else { continue }
                let mi = NSMenuItem(title: name, action: #selector(runFavorite(_:)), keyEquivalent: "")
                mi.target = self
                sm.addItem(mi)
            }
            let mi = NSMenuItem(title: "Favorites", action: nil, keyEquivalent: ""); mi.submenu = sm
            menu.addItem(mi)
        }

        // New File
        let nfs = configs["newFiles"] as? [[String: Any]] ?? []
        let activeNF = nfs.filter { $0["isEnabled"] as? Bool ?? true }
        if !activeNF.isEmpty {
            let sm = NSMenu(title: "New File")
            for nf in activeNF {
                guard let nm = nf["name"] as? String, let ext = nf["fileExtension"] as? String else { continue }
                let mi = NSMenuItem(title: "\(nm).\(ext)", action: #selector(runNewFile(_:)), keyEquivalent: "")
                mi.target = self
                sm.addItem(mi)
            }
            let mi = NSMenuItem(title: "New File", action: nil, keyEquivalent: ""); mi.submenu = sm
            menu.addItem(mi)
        }

        // Send To
        let sts = configs["sendTo"] as? [[String: Any]] ?? []
        let activeST = sts.filter { $0["isEnabled"] as? Bool ?? true }
        if !activeST.isEmpty {
            let sm = NSMenu(title: "Send To")
            for st in activeST {
                guard let nm = st["name"] as? String else { continue }
                let isMove = (st["action"] as? String) == "move"
                let mi = NSMenuItem(title: "\(isMove ? "Move to" : "Copy to") \(nm)", action: #selector(runSendTo(_:)), keyEquivalent: "")
                mi.target = self
                sm.addItem(mi)
            }
            let mi = NSMenuItem(title: "Send To", action: nil, keyEquivalent: ""); mi.submenu = sm
            menu.addItem(mi)
        }

        return menu.items.isEmpty ? nil : menu
    }

    // MARK: - Actions

    @objc private func runItem(_ sender: NSMenuItem) {
        let items = (loadConfig()["items"] as? [[String: Any]]) ?? []
        guard let script = items.first(where: { ($0["name"] as? String) == sender.title })?["script"] as? String
        else { return }
        submit(script)
    }

    @objc private func runNewFile(_ sender: NSMenuItem) {
        let nfs = (loadConfig()["newFiles"] as? [[String: Any]]) ?? []
        let title = sender.title
        guard let nf = nfs.first(where: { "\($0["name"] as? String ?? "").\($0["fileExtension"] as? String ?? "")" == title }),
              let nm = nf["name"] as? String, let ext = nf["fileExtension"] as? String
        else { return }
        let content = nf["templateContent"] as? String ?? ""
        let destDir = FIFinderSyncController.default().targetedURL()?.path
            ?? realHome() + "/Desktop"
        let script = "cat > \"\(destDir)/\(nm).\(ext)\" << 'EOF'\n\(content)\nEOF"
        submit(script)
    }

    @objc private func runSendTo(_ sender: NSMenuItem) {
        let sts = (loadConfig()["sendTo"] as? [[String: Any]]) ?? []
        let title = sender.title
        let isMove = title.hasPrefix("Move to ")
        let name = String(title.dropFirst(isMove ? 8 : 8))
        guard let st = sts.first(where: { ($0["name"] as? String) == name }),
              let targetPath = st["targetPath"] as? String else { return }
        let files = FIFinderSyncController.default().selectedItemURLs() ?? []
        let dest = targetPath.replacingOccurrences(of: "~", with: realHome())
        let paths = files.map { "\"\($0.path)\"" }.joined(separator: " ")
        let script = "\(isMove ? "mv" : "cp -R") \(paths) \"\(dest)/\""
        submit(script)
    }

    @objc private func runFavorite(_ sender: NSMenuItem) {
        let favs = (loadConfig()["favorites"] as? [[String: Any]]) ?? []
        guard let fav = favs.first(where: { ($0["name"] as? String) == sender.title }),
              let actionType = fav["actionType"] as? String else { return }
        let files = FIFinderSyncController.default().selectedItemURLs() ?? []
        var script = ""
        switch actionType {
        case "newFolder":
            let dest = files.first?.deletingLastPathComponent().path ?? realHome() + "/Desktop"
            script = "mkdir -p \"\(dest)/New Folder\""
        case "copyPath":
            script = "echo '\(files.map { $0.path }.joined(separator: "\n"))' | pbcopy"
        case "terminalHere":
            let dest = files.first?.deletingLastPathComponent().path ?? files.first?.path ?? realHome()
            script = "open -a Terminal \"\(dest)\""
        case "openApp":
            let target = fav["actionTarget"] as? String ?? ""
            script = "open -a \"\(target)\" \(files.map { $0.path }.joined(separator: " "))"
        default: return
        }
        guard !script.isEmpty else { return }
        submit(script)
    }

    // MARK: - Helpers

    private func submit(_ script: String) {
        guard let data = try? JSONSerialization.data(withJSONObject: ["script": script]),
              let dir = taskDir() else { return }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try? data.write(to: dir.appendingPathComponent("\(Int(Date().timeIntervalSince1970 * 1000)).json"), options: [])
    }

    private func taskDir() -> URL? {
        URL(fileURLWithPath: realHome())
            .appendingPathComponent("Library/Containers/com.contextmenu.app.findersync/Data/TaskQueue")
    }

    private func loadConfig() -> [String: Any] {
        let url = URL(fileURLWithPath: realHome())
            .appendingPathComponent("Library/Containers/com.contextmenu.app.findersync/Data/ContextMenu.json")
        guard let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return [:] }
        return json
    }

    /// NSHomeDirectory() returns sandbox container path. Go up 4 levels to reach real home.
    private func realHome() -> String {
        var url = URL(fileURLWithPath: NSHomeDirectory())
        for _ in 0..<4 { url = url.deletingLastPathComponent() }
        return url.path
    }

    private func hasMatch(_ urls: [URL], types: [String]) -> Bool {
        urls.contains { ($0.typeIdentifier).map { types.contains($0) } ?? false }
    }
}

extension URL {
    var typeIdentifier: String? {
        try? resourceValues(forKeys: [.typeIdentifierKey]).typeIdentifier
    }
}
