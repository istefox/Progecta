// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Importazione",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [
        .library(name: "Importazione", targets: ["Importazione"]),
    ],
    dependencies: [
        .package(path: "../Dominio"),
        .package(path: "../Archivio"),
    ],
    targets: [
        .target(
            name: "Importazione",
            dependencies: [
                "Dominio",
                "Archivio",
            ]
        ),
        .testTarget(
            name: "ImportazioneTests",
            dependencies: ["Importazione"]
        ),
    ]
)
