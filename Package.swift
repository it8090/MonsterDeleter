// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MonsterDeleter",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "MonsterDeleter", targets: ["MonsterDeleter"])],
    targets: [
        .executableTarget(name: "MonsterDeleter"),
        .testTarget(name: "MonsterDeleterTests", dependencies: ["MonsterDeleter"])
    ]
)
