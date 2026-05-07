// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ContextMenu",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "ContextMenu",
            path: "Sources/ContextMenu",
            exclude: [
                "Extensions/FinderSync",
                "App/ContextMenu.entitlements",
            ]
        ),
        .testTarget(
            name: "ContextMenuTests",
            dependencies: ["ContextMenu"],
            path: "Tests/ContextMenuTests"
        ),
    ]
)
