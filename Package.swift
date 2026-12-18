// swift-tools-version: 6.1

import PackageDescription

let package = Package(
    name: "CrashReportKit",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "CrashReportKit",
            targets: ["CrashReportKit"],
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/weichsel/ZIPFoundation.git", from: "0.9.19"),
    ],
    targets: [
        .target(
            name: "CrashReportKit",
            dependencies: [
                .product(name: "ZIPFoundation", package: "ZIPFoundation"),
            ],
        ),
        .testTarget(
            name: "CrashReportKitTests",
            dependencies: [
                "CrashReportKit",
                .product(name: "ZIPFoundation", package: "ZIPFoundation"),
            ],
        ),
    ],
)
