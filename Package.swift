// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Elements",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Elements", targets: ["Elements"])
    ],
    targets: [
        .executableTarget(
            name: "Elements",
            path: "Sources/Elements"
        )
    ]
)
