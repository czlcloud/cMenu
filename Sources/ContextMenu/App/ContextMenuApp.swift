import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)

        // Auto-register FinderSync extension
        registerExtension()

        // Poll App Group TaskQueue for script execution requests from FinderSync extension
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            self.pollTaskQueue()
        }
    }

    private func registerExtension() {
        guard let pluginsDir = Bundle.main.builtInPlugInsURL else { return }
        let extURL = pluginsDir.appendingPathComponent("ContextMenuFinderSync.appex")
        guard FileManager.default.fileExists(atPath: extURL.path) else { return }

        // Register
        let add = Process()
        add.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
        add.arguments = ["-a", extURL.path]
        try? add.run()
        add.waitUntilExit()

        // Enable
        let enable = Process()
        enable.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
        enable.arguments = ["-e", "use", "-i", "com.contextmenu.app.findersync"]
        try? enable.run()
        enable.waitUntilExit()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    private func taskQueueDir() -> URL? {
        // Extension writes to sandbox container (App Group not provisioned)
        let c = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Containers/com.contextmenu.app.findersync/Data/TaskQueue")
        try? FileManager.default.createDirectory(at: c, withIntermediateDirectories: true)
        return c
    }

    private func pollTaskQueue() {
        guard let dir = taskQueueDir() else { return }
        guard let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return }

        for file in files where file.pathExtension == "json" {
            guard let data = try? Data(contentsOf: file),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let script = json["script"] as? String else {
                try? FileManager.default.removeItem(at: file); continue
            }
            try? FileManager.default.removeItem(at: file)
            executeScript(script)
        }
    }

    private func executeScript(_ script: String) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/zsh")
        proc.arguments = ["-c", script]
        try? proc.run()
        proc.waitUntilExit()
    }
}

@main
struct ContextMenuApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            MainWindow()
        }
        .windowStyle(.titleBar)
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandGroup(replacing: .appInfo) {}
        }
    }
}
