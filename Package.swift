// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "SwiftCardanoTokenRegistry",
    platforms: [
        .iOS(.v16),
        .macOS(.v14),
        .watchOS(.v8),
        .tvOS(.v15),
        .visionOS(.v1),
        .macCatalyst(.v15),
    ],
    products: [
        .library(
            name: "SwiftCardanoTokenRegistry",
            targets: ["SwiftCardanoTokenRegistry"]),
        .library(
            name: "SwiftCardanoTokenRegistryClient",
            targets: ["SwiftCardanoTokenRegistryClient"]),
        .executable(
            name: "token-metadata",
            targets: ["token-metadata"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.6.2"),
        .package(url: "https://github.com/apple/swift-crypto.git", from: "4.5.0"),
        .package(url: "https://github.com/Kingpin-Apps/swift-cbor-codable.git", from: "0.5.0"),
        .package(url: "https://github.com/Kingpin-Apps/swift-cardano-core.git", from: "0.13.1"),
        .package(url: "https://github.com/Kingpin-Apps/swift-nacl.git", .upToNextMinor(from: "2.0.0")),
        .package(url: "https://github.com/mgacy/swift-version-file-plugin", from: "0.2.1"),
    ],
    targets: [
        .target(
            name: "SwiftCardanoTokenRegistry",
            dependencies: [
                .product(name: "CBORCodable", package: "swift-cbor-codable"),
                .product(name: "SwiftCardanoCore", package: "swift-cardano-core"),
                .product(name: "SwiftNaCl", package: "swift-nacl"),
                .product(
                    name: "Crypto",
                    package: "swift-crypto",
                    condition: .when(platforms: [.linux])
                ),
            ]),
        .target(
            name: "SwiftCardanoTokenRegistryClient",
            dependencies: ["SwiftCardanoTokenRegistry"]),
        .executableTarget(
            name: "token-metadata",
            dependencies: [
                "SwiftCardanoTokenRegistry",
                "SwiftCardanoTokenRegistryClient",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "SwiftCardanoCore", package: "swift-cardano-core"),
            ]),
        .testTarget(
            name: "SwiftCardanoTokenRegistryTests",
            dependencies: ["SwiftCardanoTokenRegistry"]
        ),
        .testTarget(
            name: "SwiftCardanoTokenRegistryClientTests",
            dependencies: ["SwiftCardanoTokenRegistryClient"]
        ),
        .testTarget(
            name: "token-metadataTests",
            dependencies: ["token-metadata"]
        ),
    ]
)
