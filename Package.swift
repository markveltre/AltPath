// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WinKeysForExcel",
    platforms: [.macOS(.v14)],
    dependencies: [
        // Silent auto-updates (AutoUpdate.swift). On only in public release builds.
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.6.0"),
    ],
    targets: [
        .target(name: "WinKeysCore"),
        .executableTarget(
            name: "WinKeysForExcel",
            dependencies: ["WinKeysCore", .product(name: "Sparkle", package: "Sparkle")],
            // Sparkle.framework is embedded in Contents/Frameworks by build.sh.
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .testTarget(name: "WinKeysCoreTests", dependencies: ["WinKeysCore"]),
        .testTarget(name: "WinKeysForExcelTests", dependencies: ["WinKeysForExcel"]),
    ]
)
