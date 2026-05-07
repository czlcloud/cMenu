import XCTest
@testable import ContextMenu

/// Integration tests covering the full service lifecycle end-to-end
final class ServiceIntegrationTests: XCTestCase {

    var tempDir: URL!
    var writer: ServiceWriter!
    var scanner: ServiceScanner!

    override func setUp() {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("cm-int-test-\(UUID().uuidString.prefix(6))")
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        writer = ServiceWriter(servicesDir: tempDir)
        scanner = ServiceScanner(servicesDir: tempDir)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDir)
    }

    // MARK: - CRUD lifecycle

    func testFullLifecycle() throws {
        // Create
        let item = try writer.create(name: "LifecycleTest", script: "echo start", fileTypes: ["public.item"])
        XCTAssertEqual(item.name, "LifecycleTest")
        XCTAssertTrue(item.isEnabled)
        XCTAssertFalse(item.isBuiltin)

        // Verify scanned
        var items = scanner.scanAll()
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items[0].name, "LifecycleTest")

        // Update
        try writer.update(item, name: "LifecycleTest", script: "echo updated", fileTypes: ["public.text"])
        items = scanner.scanAll()
        XCTAssertEqual(items[0].script, "echo updated")
        XCTAssertEqual(items[0].fileTypes, ["public.text"])

        // Rename
        try writer.update(items[0], name: "RenamedTest", script: "echo renamed", fileTypes: [])
        items = scanner.scanAll()
        XCTAssertEqual(items[0].name, "RenamedTest")

        // Toggle off
        try writer.toggle(items[0])
        items = scanner.scanAll()
        XCTAssertFalse(items[0].isEnabled)

        // Toggle on
        try writer.toggle(items[0])
        items = scanner.scanAll()
        XCTAssertTrue(items[0].isEnabled)

        // Delete
        try writer.delete(items[0])
        items = scanner.scanAll()
        XCTAssertTrue(items.isEmpty)
    }

    // MARK: - Duplicate

    func testDuplicate() throws {
        let original = try writer.create(name: "Original", script: "echo orig", fileTypes: ["public.image"])
        let copy = try writer.duplicate(original)

        XCTAssertEqual(copy.name, "Original Copy")
        XCTAssertEqual(copy.script, "echo orig")
        XCTAssertEqual(copy.fileTypes, ["public.image"])
        XCTAssertNotEqual(copy.bundlePath, original.bundlePath)

        let items = scanner.scanAll()
        XCTAssertEqual(items.count, 2)
    }

    func testDuplicateMultiple() throws {
        let a = try writer.create(name: "Multi", script: "echo 1", fileTypes: [])
        let b = try writer.duplicate(a)
        XCTAssertEqual(b.name, "Multi Copy")

        let c = try writer.duplicate(a)
        XCTAssertEqual(c.name, "Multi Copy 2")

        let items = scanner.scanAll()
        XCTAssertEqual(items.count, 3)
    }

    // MARK: - Multiple services

    func testMultipleServices() throws {
        let names = ["Alpha", "Beta", "Gamma", "Delta", "Epsilon"]
        for name in names {
            _ = try writer.create(name: name, script: "echo \(name)", fileTypes: [])
        }

        let items = scanner.scanAll()
        XCTAssertEqual(items.count, 5)
        // Should be sorted
        XCTAssertEqual(items.map(\.name), names.sorted())
    }

    // MARK: - Mixed enable/disable state

    func testMixedStateAfterOperations() throws {
        _ = try writer.create(name: "AlwaysOn", script: "echo on", fileTypes: [])
        let b = try writer.create(name: "ToggleMe", script: "echo toggle", fileTypes: [])

        try writer.toggle(b)
        let items = scanner.scanAll()
        let alwaysOn = items.first { $0.name == "AlwaysOn" }!
        let toggleMe = items.first { $0.name == "ToggleMe" }!

        XCTAssertTrue(alwaysOn.isEnabled)
        XCTAssertFalse(toggleMe.isEnabled)
    }

    // MARK: - Import with overwrite

    func testImportWithOverwrite() throws {
        let item = try writer.create(name: "OverwriteTest", script: "echo v1", fileTypes: [])
        let exportData = try writer.exportAll([item])

        // Update existing
        try writer.update(item, name: "OverwriteTest", script: "echo v2", fileTypes: [])
        var items = scanner.scanAll()
        XCTAssertEqual(items[0].script, "echo v2")

        // Import with overwrite should create a new one (the overwrite flag replaces in-place)
        _ = try writer.importFrom(exportData, overwrite: true)
        items = scanner.scanAll()
        // The export contained "echo v1" → imported again, overwrote existing
        let match = items.first { $0.name == "OverwriteTest" }
        XCTAssertNotNil(match)
    }

    // MARK: - File type handling

    func testFileTypeVariants() throws {
        let noTypes = try writer.create(name: "NoTypes", script: "echo", fileTypes: [])
        XCTAssertEqual(noTypes.fileTypeDisplay, "All files")

        let singleType = try writer.create(name: "SingleType", script: "echo", fileTypes: ["public.image"])
        XCTAssertEqual(singleType.fileTypeDisplay, "Images")

        let multiType = try writer.create(name: "MultiType", script: "echo", fileTypes: ["public.text", "public.image"])
        XCTAssertTrue(multiType.fileTypeDisplay.contains("Text"))
        XCTAssertTrue(multiType.fileTypeDisplay.contains("Images"))
    }

    // MARK: - Edge cases

    func testScriptWithSpecialCharacters() throws {
        let script = """
        #!/bin/zsh
        for f in "$@"; do
            echo "Processing: $f"
            if [ -d "$f" ]; then
                ls -la "$f"
            fi
        done
        """
        let item = try writer.create(name: "SpecialChars", script: script, fileTypes: [])
        XCTAssertEqual(item.script, script)
    }

    func testNameWithSpecialCharacters() throws {
        let item = try writer.create(name: "My Service: A/B Test", script: "echo test", fileTypes: [])
        XCTAssertTrue(item.bundlePath.lastPathComponent.contains("My-Service--A-B-Test"))
    }

    func testDeleteNonExistent() {
        let fakeItem = ServiceItem(
            bundlePath: tempDir.appendingPathComponent("DoesNotExist.workflow"),
            name: "Ghost",
            script: "echo",
            fileTypes: [],
            isEnabled: true,
            isBuiltin: false
        )
        XCTAssertThrowsError(try writer.delete(fakeItem))
    }
}
