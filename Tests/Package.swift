// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "TestingTests",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "t_testing", targets: ["TestingTests"]),
    ],
    dependencies: [
        .package(path: ".."),
    ],
    targets: [
        .executableTarget(
            name: "TestingTests",
            dependencies: [
                .product(name: "Testing", package: "Testing"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
