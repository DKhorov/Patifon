// swift-tools-version: 6.0

/*
ATOMGLIDE LABS · PRODUCT TECHNICAL PASSPORT

Product Name:    AtomGlide Patifon
Product Build:   940384HJ32
Product ID:      2312388
Product Version: 1.0.0.0
Product Type:    Software for macOS
IOP:             3485-23472-23244
Product Company: AtomGlide Labs
Product Author:  Dmitry Khorov
Product Date:    01.01.2027
*/

import PackageDescription

let package = Package(
    name: "Patifon",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Patifon", targets: ["Patifon"])
    ],
    targets: [
        .executableTarget(
            name: "Patifon",
            path: "Sources/YandexMusicMac",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "PatifonTests",
            dependencies: ["Patifon"],
            path: "Tests/PatifonTests"
        )
    ]
)
