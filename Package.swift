// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "AppReclaim",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "AppReclaim", targets: ["AppReclaim"])
    ],
    targets: [
        .executableTarget(
            name: "AppReclaim",
            path: "Sources/AppReclaim"
        )
    ]
)
