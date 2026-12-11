// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Archivio",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [
        .library(name: "Archivio", targets: ["Archivio"]),
    ],
    dependencies: [
        .package(path: "../Dominio"),
        .package(url: "https://github.com/pointfreeco/sqlite-data", from: "1.12.0"),
    ],
    targets: [
        .target(
            name: "Archivio",
            dependencies: [
                "Dominio",
                .product(name: "SQLiteData", package: "sqlite-data"),
            ]
        ),
        .testTarget(
            name: "ArchivioTests",
            dependencies: [
                "Archivio",
                "Dominio",
                .product(name: "SQLiteData", package: "sqlite-data"),
            ]
        ),
    ]
)
