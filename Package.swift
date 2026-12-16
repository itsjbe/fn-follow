// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "FnFollow",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(
            name: "FnFollow",
            swiftSettings: [.defaultIsolation(MainActor.self)],
            linkerSettings: [.linkedFramework("IOKit"), .linkedFramework("AppKit")]
        ),
    ]
)
