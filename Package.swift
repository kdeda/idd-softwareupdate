// swift-tools-version:6.1
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "idd-softwareupdate",
    platforms: [
        .macOS(.v11)
    ],
    products: [
        .library(
            name: "IDDSoftwareUpdate",
            targets: ["IDDSoftwareUpdate"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/kdeda/idd-log4-swift.git", "2.4.1" ..< "3.0.0"),
        // .package(name: "idd-log4-swift", path: "../idd-log4-swift"),
        .package(url: "https://github.com/kdeda/idd-alert.git", "3.0.5" ..< "4.0.0"),
        // .package(name: "idd-alert", path: "../idd-alert"),
        .package(url: "https://github.com/kdeda/idd-swift.git", "2.8.2" ..< "3.0.0"),
        .package(url: "https://github.com/kdeda/idd-swiftui.git", "2.2.3" ..< "3.0.0"),
        .package(url: "https://github.com/pointfreeco/swift-composable-architecture.git", exact: "1.23.3") // because macOS 11
    ],
    targets: [
        .target(
            name: "IDDSoftwareUpdate",
            dependencies: [
                .product(name: "Log4swift", package: "idd-log4-swift"),
                .product(name: "IDDAlert", package: "idd-alert"),
                .product(name: "IDDSwift", package: "idd-swift"),
                .product(name: "IDDSwiftUI", package: "idd-swiftui"),
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture")
            ]
        ),
        .testTarget(
            name: "IDDSoftwareUpdateTests",
            dependencies: [
                "IDDSoftwareUpdate"
            ]
        )
    ]
)
