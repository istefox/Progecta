// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Esportazioni",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [
        .library(name: "Esportazioni", targets: ["Esportazioni"]),
    ],
    dependencies: [
        .package(path: "../Dominio"),
        .package(path: "../Archivio"),
    ],
    targets: [
        .target(
            name: "Esportazioni",
            dependencies: [
                "Dominio",
                "Archivio",
            ]
        ),
        .testTarget(
            name: "EsportazioniTests",
            dependencies: ["Esportazioni"]
        ),
    ]
)
