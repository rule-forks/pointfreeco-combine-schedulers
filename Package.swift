// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "pointfreeco-combine-schedulers",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "CombineSchedulers", targets: ["CombineSchedulers"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/clock", branch: "main"),
        .package(url: "https://github.com/rule-codes/lock", branch: "main"),
        .package(url: "https://github.com/rule-forks/pointfreeco-swift-concurrency-extras", branch: "main"),
        .package(url: "https://github.com/rule-forks/pointfreeco-swift-issue-reporting", branch: "main"),
    ],
    targets: [
        .target(
            name: "CombineSchedulers",
            dependencies: [
                .product(name: "Clock Concurrency", package: "clock"),
                .product(name: "Lock", package: "lock"),
                .product(name: "ConcurrencyExtras", package: "pointfreeco-swift-concurrency-extras"),
                .product(name: "IssueReporting", package: "pointfreeco-swift-issue-reporting"),
            ]
        ),
        .testTarget(
            name: "CombineSchedulersTests",
            dependencies: [
                .target(name: "CombineSchedulers")
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro, .test].contains(target.type) {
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

for target in package.targets where target.type == .test {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("ImmutableWeakCaptures"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
        ]
}
