// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "CodeEditor",
    // Raised minimum platform versions to enable native editor (AppKit on macOS 15+, UIKit on iPadOS 18+)
    platforms: [
        .iOS(.v18),
        .macOS(.v15)
    ],
    products: [
        .library(
            name: "CodeEditor",
            targets: ["CodeEditor"]
        ),
        .executable(
            name: "CodeEditorShowCase",
            targets: ["CodeEditorShowCase"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-format.git", from: "510.1.0")
    ],
    targets: [
        .target(
            name: "CodeEditor",
            dependencies: []
        ),
        .executableTarget(
            name: "CodeEditorShowCase",
            dependencies: ["CodeEditor"]
        ),
        .testTarget(
            name: "CodeEditorTests",
            dependencies: ["CodeEditor"]
        ),

    ],
    swiftLanguageModes: [.v6]
)
