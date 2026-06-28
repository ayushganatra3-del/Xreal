import Foundation

/// A named bundle of `DisplaySettings` the user can switch between.
struct Profile: Identifiable, Codable, Sendable, Equatable, Hashable {
    let id: UUID
    var name: String
    /// SF Symbol name shown in the menu and lists.
    var symbolName: String
    /// Built-in profiles ship with the app and cannot be deleted (only reset).
    var isBuiltIn: Bool
    var settings: DisplaySettings

    init(
        id: UUID = UUID(),
        name: String,
        symbolName: String,
        isBuiltIn: Bool = false,
        settings: DisplaySettings
    ) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.isBuiltIn = isBuiltIn
        self.settings = settings
    }
}

extension Profile {
    // Stable IDs so built-ins keep their identity across launches and JSON reloads.
    static let coding = Profile(
        id: UUID(uuidString: "00000000-0000-0000-0000-0000000C0D11")!,
        name: "Coding",
        symbolName: "chevron.left.forwardslash.chevron.right",
        isBuiltIn: true,
        settings: DisplaySettings(
            brightness: 5,
            tint: .shade,
            screenSizeInches: 120,
            screenDistanceMeters: 3.5,
            position: .centered,
            anchored: true
        )
    )

    static let movie = Profile(
        id: UUID(uuidString: "00000000-0000-0000-0000-00000000F11E")!,
        name: "Movie",
        symbolName: "film",
        isBuiltIn: true,
        settings: DisplaySettings(
            brightness: 6,
            tint: .theatre,
            screenSizeInches: 160,
            screenDistanceMeters: 4.5,
            position: .centered,
            anchored: true
        )
    )

    static let libraryBright = Profile(
        id: UUID(uuidString: "00000000-0000-0000-0000-00000000B009")!,
        name: "Library Bright",
        symbolName: "books.vertical",
        isBuiltIn: true,
        settings: DisplaySettings(
            brightness: 7,
            tint: .clear,
            screenSizeInches: 110,
            screenDistanceMeters: 3.0,
            position: .centered,
            anchored: true
        )
    )

    static let night = Profile(
        id: UUID(uuidString: "00000000-0000-0000-0000-0000000019E1")!,
        name: "Night",
        symbolName: "moon.stars",
        isBuiltIn: true,
        settings: DisplaySettings(
            brightness: 2,
            tint: .shade,
            screenSizeInches: 120,
            screenDistanceMeters: 4.0,
            position: .centered,
            anchored: true
        )
    )

    static let travel = Profile(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000787A11")!,
        name: "Travel",
        symbolName: "airplane",
        isBuiltIn: true,
        settings: DisplaySettings(
            brightness: 4,
            tint: .theatre,
            screenSizeInches: 130,
            screenDistanceMeters: 4.0,
            position: .centered,
            anchored: false,
            sideViewEnabled: false
        )
    )

    /// The five built-in profiles, in display order.
    static let builtIns: [Profile] = [coding, movie, libraryBright, night, travel]

    static let builtInIDs: Set<UUID> = Set(builtIns.map(\.id))
}
