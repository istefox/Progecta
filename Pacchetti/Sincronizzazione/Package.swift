// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Sincronizzazione",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [
        .library(name: "Sincronizzazione", targets: ["Sincronizzazione"]),
    ],
    dependencies: [
        .package(path: "../Dominio"),
        .package(path: "../Archivio"),
    ],
    targets: [
        .target(
            name: "Sincronizzazione",
            dependencies: [
                "Dominio",
                "Archivio",
            ]
        ),
        .testTarget(
            name: "SincronizzazioneTests",
            dependencies: ["Sincronizzazione"]
        ),
    ]
)
