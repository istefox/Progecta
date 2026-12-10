// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Posta",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [
        .library(name: "Posta", targets: ["Posta"]),
    ],
    dependencies: [
        .package(path: "../Dominio"),
        .package(path: "../Archivio"),
        .package(path: "../Importazione"),
    ],
    targets: [
        .target(
            name: "Posta",
            dependencies: [
                "Dominio",
                "Archivio",
                "Importazione",
            ]
        ),
        .testTarget(
            name: "PostaTests",
            dependencies: ["Posta"]
        ),
    ]
)
