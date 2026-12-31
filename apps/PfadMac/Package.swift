// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "PfadMac",
    platforms: [
        .macOS(.v26)
    ],
    products: [
        .executable(name: "PfadMac", targets: ["PfadMac"])
    ],
    targets: [
        .executableTarget(
            name: "PfadMac",
            path: "Sources/PfadMac"
        )
    ]
)
