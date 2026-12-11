// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Interfaccia",
    defaultLocalization: "it",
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
            ],
            resources: [
                // Colour asset catalog (ticket 0.6) and Italian string catalog
                // `Localizable.xcstrings` (ticket 0.7).
                .process("Risorse"),
            ]
        ),
        .testTarget(
            name: "InterfacciaTests",
            dependencies: ["Interfaccia", "Dominio"],
            resources: [
                // Copy of docs/Progecta_Mockup/Lotto_A_Sistema_di_design/tokens.json, the source
                // of Strumenti/genera-gettoni.swift and of the coherence tests.
                .copy("Risorse/tokens.json"),
            ]
        ),
    ]
)
