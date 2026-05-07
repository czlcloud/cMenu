import XCTest
@testable import ContextMenu

final class ServiceScannerTests: XCTestCase {

    var tempDir: URL!

    override func setUp() {
        tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("cm-test-\(UUID().uuidString.prefix(6))")
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDir)
    }

    func testScanEmptyDir() {
        let scanner = ServiceScanner(servicesDir: tempDir)
        XCTAssertTrue(scanner.scanAll().isEmpty)
    }

    func testScanAndParseWorkflow() throws {
        // Create a test workflow
        let bundle = tempDir.appendingPathComponent("Test.workflow")
        let contents = bundle.appendingPathComponent("Contents")
        try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)

        let wflow: [String: Any] = [
            "actions": [[
                "actionID": "com.apple.RunShellScript",
                "parameters": ["COMMAND_STRING": "echo hello", "shell": "/bin/zsh"],
            ]],
        ]
        let wflowData = try PropertyListSerialization.data(fromPropertyList: wflow, format: .xml, options: 0)
        try wflowData.write(to: contents.appendingPathComponent("document.wflow"))

        let info: [String: Any] = [
            "NSServices": [[
                "NSMenuItem": ["default": "Test Service"],
                "NSSendFileTypes": ["public.item"],
            ]],
        ]
        let infoData = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        try infoData.write(to: contents.appendingPathComponent("Info.plist"))

        let scanner = ServiceScanner(servicesDir: tempDir)
        let items = scanner.scanAll()

        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items[0].name, "Test Service")
        XCTAssertEqual(items[0].script, "echo hello")
        XCTAssertEqual(items[0].fileTypes, ["public.item"])
        XCTAssertTrue(items[0].isEnabled)
        XCTAssertFalse(items[0].isBuiltin)
    }

    func testScanDisabledWorkflow() throws {
        let bundle = tempDir.appendingPathComponent("Disabled.workflow.disabled")
        let contents = bundle.appendingPathComponent("Contents")
        try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)

        let wflow: [String: Any] = [
            "actions": [[
                "actionID": "com.apple.RunShellScript",
                "parameters": ["COMMAND_STRING": "echo off", "shell": "/bin/zsh"],
            ]],
        ]
        try PropertyListSerialization.data(fromPropertyList: wflow, format: .xml, options: 0)
            .write(to: contents.appendingPathComponent("document.wflow"))

        let scanner = ServiceScanner(servicesDir: tempDir)
        let items = scanner.scanAll()

        XCTAssertEqual(items.count, 1)
        XCTAssertFalse(items[0].isEnabled)
    }

    func testValidateGoodScript() {
        let scanner = ServiceScanner()
        XCTAssertNil(scanner.validateScript("echo hello"))
    }

    func testValidateBadScript() {
        let scanner = ServiceScanner()
        let result = scanner.validateScript("if fi")
        XCTAssertNotNil(result)
    }

    func testValidateEmptyScript() {
        let scanner = ServiceScanner()
        let result = scanner.validateScript("")
        XCTAssertNotNil(result)
    }
}
