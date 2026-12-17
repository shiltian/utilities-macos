// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "UtilitiesCore",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "UtilitiesCore", targets: ["UtilitiesCore"]),
    ],
    dependencies: [
        // 0.x releases may break source compatibility in minor versions.
        .package(url: "https://github.com/swiftlang/swift-markdown.git", .upToNextMinor(from: "0.7.3")),
        .package(url: "https://github.com/swiftlang/swift-cmark.git", .upToNextMinor(from: "0.7.1")),
    ],
    targets: [
        .target(
            name: "UtilitiesCore",
            dependencies: [
                .product(name: "Markdown", package: "swift-markdown"),
                .product(name: "cmark-gfm", package: "swift-cmark"),
                .product(name: "cmark-gfm-extensions", package: "swift-cmark"),
            ]
        ),
        .testTarget(
            name: "UtilitiesCoreTests",
            dependencies: ["UtilitiesCore"]
        ),
    ]
)
