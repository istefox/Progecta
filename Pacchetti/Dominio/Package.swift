// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Dominio",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [
        .library(name: "Dominio", targets: ["Dominio"]),
    ],
    targets: [
        .target(
            name: "Dominio"
        ),
        .testTarget(
            name: "DominioTests",
            dependencies: ["Dominio"]
        ),
    ]
)
