import XCTest
@testable import ContextMenu

final class ServiceWriterTests: XCTestCase {

    var tempDir: URL!
    var writer: ServiceWriter!
    var scanner: ServiceScanner!

    override func setUp() {
        tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("cm-test-\(UUID().uuidString.prefix(6))")
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        writer = ServiceWriter(servicesDir: tempDir)
        scanner = ServiceScanner(servicesDir: tempDir)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDir)
    }

    func testCreateAndDelete() throws {
        let item = try writer.create(name: "My Service", script: "echo test", fileTypes: [])
        XCTAssertEqual(item.name, "My Service")
        XCTAssertTrue(item.isEnabled)
        XCTAssertTrue(FileManager.default.fileExists(atPath: item.bundlePath.path))

        try writer.delete(item)
        XCTAssertFalse(FileManager.default.fileExists(atPath: item.bundlePath.path))
    }

    func testCreateDuplicateName() throws {
        _ = try writer.create(name: "Unique", script: "echo a", fileTypes: [])
        XCTAssertThrowsError(try writer.create(name: "Unique", script: "echo b", fileTypes: [])) { error in
            XCTAssertTrue(error is ServiceError)
        }
    }

    func testToggle() throws {
        let item = try writer.create(name: "ToggleTest", script: "echo x", fileTypes: [])

        try writer.toggle(item)
        let items = scanner.scanAll()
        XCTAssertEqual(items.count, 1)
        XCTAssertFalse(items[0].isEnabled)

        try writer.toggle(items[0])
        let items2 = scanner.scanAll()
        XCTAssertTrue(items2[0].isEnabled)
    }

    func testExportImportRoundtrip() throws {
        let item = try writer.create(name: "ExportMe", script: "echo export", fileTypes: ["public.item"])

        let exportData = try writer.exportAll([item])
        XCTAssertFalse(exportData.isEmpty)

        // Delete original
        try writer.delete(item)

        // Import
        let imported = try writer.importFrom(exportData)
        XCTAssertEqual(imported.count, 1)
        XCTAssertEqual(imported[0].name, "ExportMe")
        XCTAssertEqual(imported[0].script, "echo export")
    }

    func testImportInvalidData() {
        XCTAssertThrowsError(try writer.importFrom(Data("bad json".utf8))) { error in
            XCTAssertTrue(error is ServiceError)
        }
    }

    func testCreateEmptyName() {
        XCTAssertThrowsError(try writer.create(name: "", script: "echo", fileTypes: []))
    }

    func testCreateEmptyScript() {
        XCTAssertThrowsError(try writer.create(name: "X", script: "", fileTypes: []))
    }
}
