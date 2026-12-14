// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WinKeysForExcel",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "WinKeysCore"),
        .executableTarget(name: "WinKeysForExcel", dependencies: ["WinKeysCore"]),
        .testTarget(name: "WinKeysCoreTests", dependencies: ["WinKeysCore"]),
        .testTarget(name: "WinKeysForExcelTests", dependencies: ["WinKeysForExcel"]),
    ]
)
