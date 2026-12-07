// swift-tools-version: 6.2
import PackageDescription

let grdb = Target.Dependency.product(name: "GRDB", package: "GRDB.swift")

let package = Package(
    name: "Deck",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "Deck", targets: ["Deck"]),
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift.git", exact: "7.12.1"),
    ],
    targets: [
        .target(name: "DeckCore"),
        .target(name: "DeckThings", dependencies: ["DeckCore", grdb]),
        .target(name: "DeckCalendar", dependencies: ["DeckCore"]),
        .target(name: "DeckCapture", dependencies: ["DeckCore"]),
        .target(name: "DeckMeetings", dependencies: ["DeckCore", grdb]),
        .target(name: "DeckFixtures", dependencies: ["DeckCore"]),
        .target(name: "DeckState", dependencies: ["DeckCore"]),
        .target(name: "DeckUI", dependencies: ["DeckCore", "DeckState"]),
        .executableTarget(
            name: "Deck",
            dependencies: [
                "DeckCore", "DeckThings", "DeckCalendar", "DeckCapture", "DeckMeetings",
                "DeckFixtures", "DeckState", "DeckUI",
            ]
        ),
        .testTarget(
            name: "DeckTests",
            dependencies: ["DeckCore", "DeckThings", "DeckCalendar", "DeckCapture", "DeckMeetings", "DeckFixtures", "DeckUI"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
