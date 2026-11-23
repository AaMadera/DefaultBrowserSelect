// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DefaultBrowserSelect",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "DefaultBrowserSelect", targets: ["DefaultBrowserSelect"])
    ],
    targets: [
        .executableTarget(
            name: "DefaultBrowserSelect",
            dependencies: [],
            path: "Sources/DefaultBrowserSelect"
        ),
        .testTarget(
            name: "DefaultBrowserSelectTests",
            dependencies: ["DefaultBrowserSelect"],
            path: "Tests/DefaultBrowserSelectTests"
        )
    ]
)
