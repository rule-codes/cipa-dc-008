// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "cipa-dc-008",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "CIPA DC 008", targets: ["CIPA DC 008"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/cipa-dc", branch: "main"),
        .package(url: "https://github.com/rule-codes/angle", branch: "main"),
        .package(url: "https://github.com/rule-codes/binary", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/calendar", branch: "main", traits: ["Gregorian"]),
        .package(url: "https://github.com/rule-codes/symmetry", branch: "main"),
        .package(url: "https://github.com/rule-codes/time", branch: "main"),
    ],
    targets: [
        .target(
            name: "CIPA DC 008",
            dependencies: [
                .product(name: "CIPA DC", package: "cipa-dc"),
                .product(name: "Angle", package: "angle"),
                .product(name: "Binary", package: "binary"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Calendar Gregorian", package: "calendar"),
                .product(name: "Symmetry", package: "symmetry"),
                .product(name: "Time", package: "time"),
            ]
        ),
        .testTarget(
            name: "CIPA DC 008 Tests",
            dependencies: [
                .target(name: "CIPA DC 008")
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
