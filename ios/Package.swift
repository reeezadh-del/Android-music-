// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AvaMusicCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "AvaMusicCore", targets: ["AvaMusicCore"])
    ],
    targets: [
        .target(
            name: "AvaMusicCore",
            path: "AvaMusic",
            exclude: [
                "App/AvaMusicApp.swift",
                "Resources",
                "Services/AudioPlaybackManager.swift",
                "ViewModels/MusicPlayerStore.swift",
                "Views"
            ]
        )
    ]
)
