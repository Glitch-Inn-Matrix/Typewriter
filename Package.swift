// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TypewriterNotes",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "TypewriterNotesCore",
            targets: ["TypewriterNotesCore"]
        ),
        .executable(
            name: "TypewriterNotes",
            targets: ["TypewriterNotes"]
        )
    ],
    targets: [
        .target(
            name: "TypewriterNotesCore",
            path: "Sources/TypewriterNotesCore"
        ),
        .executableTarget(
            name: "TypewriterNotes",
            dependencies: ["TypewriterNotesCore"],
            path: "Sources/TypewriterNotes"
        ),
        .testTarget(
            name: "TypewriterNotesTests",
            dependencies: ["TypewriterNotesCore"],
            path: "Tests/TypewriterNotesTests"
        )
    ]
)
