// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Rule34Browser",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "Rule34Browser", targets: ["Rule34Browser"])
    ],
    targets: [
        .executableTarget(
            name: "Rule34Browser",
            resources: [.process("Resources")]
        ),
        .testTarget(name: "Rule34BrowserTests", dependencies: ["Rule34Browser"])
    ]
)
