// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Voce",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [
        .library(name: "Voce", targets: ["Voce"]),
    ],
    dependencies: [
        .package(path: "../Dominio"),
        .package(path: "../Archivio"),
    ],
    targets: [
        .target(
            name: "Voce",
            dependencies: [
                "Dominio",
                "Archivio",
            ]
        ),
        .testTarget(
            name: "VoceTests",
            dependencies: ["Voce"]
        ),
    ]
)
