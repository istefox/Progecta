// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Interfaccia",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [
        .library(name: "Interfaccia", targets: ["Interfaccia"]),
    ],
    dependencies: [
        .package(path: "../Dominio"),
    ],
    targets: [
        .target(
            name: "Interfaccia",
            dependencies: [
                "Dominio",
            ]
        ),
        .testTarget(
            name: "InterfacciaTests",
            dependencies: ["Interfaccia"]
        ),
    ]
)
