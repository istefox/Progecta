// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Assistente",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [
        .library(name: "Assistente", targets: ["Assistente"]),
    ],
    dependencies: [
        .package(path: "../Dominio"),
        .package(path: "../Archivio"),
    ],
    targets: [
        .target(
            name: "Assistente",
            dependencies: [
                "Dominio",
                "Archivio",
            ]
        ),
        .testTarget(
            name: "AssistenteTests",
            dependencies: ["Assistente"]
        ),
    ]
)
