// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AlbumCue",
    platforms: [
        .macOS("26.0")
    ],
    targets: [
        .executableTarget(
            name: "AlbumCue",
            path: "Sources/AlbumCue"
        )
    ]
)
