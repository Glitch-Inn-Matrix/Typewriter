import Foundation
import SwiftUI

public enum SmartFolder: String, Codable, CaseIterable, Identifiable, Sendable {
    case allNotes
    case pinned
    case trash

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .allNotes: return "All Notes"
        case .pinned: return "Pinned"
        case .trash: return "Recently Deleted"
        }
    }

    public var systemImage: String {
        switch self {
        case .allNotes: return "tray.full"
        case .pinned: return "pin"
        case .trash: return "trash"
        }
    }
}

public enum SidebarSelection: Hashable, Sendable {
    case smart(SmartFolder)
    case folder(UUID)
}

public enum FolderColor: String, Codable, CaseIterable, Identifiable, Sendable {
    case brass
    case olive
    case burgundy
    case sepia
    case slate
    case forest

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .brass: return "Aged Brass"
        case .olive: return "Underwood Olive"
        case .burgundy: return "Ribbon Red"
        case .sepia: return "Sepia Ink"
        case .slate: return "Steel Platen"
        case .forest: return "Banker Green"
        }
    }

    public var color: Color {
        switch self {
        case .brass: return Color(red: 0.77, green: 0.60, blue: 0.28)
        case .olive: return Color(red: 0.48, green: 0.53, blue: 0.36)
        case .burgundy: return Color(red: 0.65, green: 0.20, blue: 0.19)
        case .sepia: return Color(red: 0.58, green: 0.42, blue: 0.27)
        case .slate: return Color(red: 0.47, green: 0.51, blue: 0.54)
        case .forest: return Color(red: 0.24, green: 0.44, blue: 0.33)
        }
    }
}

public struct NoteFolder: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var iconName: String
    public var colorTag: FolderColor
    public var createdAt: Date
    public var sortOrder: Int

    public init(
        id: UUID = UUID(),
        name: String,
        iconName: String = "folder",
        colorTag: FolderColor = .brass,
        createdAt: Date = Date(),
        sortOrder: Int = 0
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.colorTag = colorTag
        self.createdAt = createdAt
        self.sortOrder = sortOrder
    }

    public static let availableIcons: [String] = [
        "folder",
        "doc.text",
        "book.closed",
        "envelope",
        "newspaper",
        "archivebox",
        "briefcase",
        "bookmark",
        "pencil.and.outline",
        "tray"
    ]
}

public enum PaperStyle: String, Codable, CaseIterable, Identifiable, Sendable {
    case cottonIvory
    case agedParchment
    case ruledLedger
    case legalYellow
    case carbonNight

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .cottonIvory: return "Cotton Ivory"
        case .agedParchment: return "Aged Parchment"
        case .ruledLedger: return "Ruled Ledger"
        case .legalYellow: return "Vintage Legal Pad"
        case .carbonNight: return "Carbon Night"
        }
    }

    public var isDark: Bool {
        self == .carbonNight
    }

    public var hasRuledLines: Bool {
        self == .ruledLedger || self == .legalYellow
    }
}

public enum TypewriterFontChoice: String, Codable, CaseIterable, Identifiable, Sendable {
    case americanTypewriter
    case courierNew
    case courier
    case menlo

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .americanTypewriter: return "American Typewriter"
        case .courierNew: return "Courier New"
        case .courier: return "Classic Courier"
        case .menlo: return "Monospace Elite"
        }
    }

    public var familyName: String {
        switch self {
        case .americanTypewriter: return "American Typewriter"
        case .courierNew: return "Courier New"
        case .courier: return "Courier"
        case .menlo: return "Menlo"
        }
    }
}

public enum SoundProfile: String, Codable, CaseIterable, Identifiable, Sendable {
    case underwoodNo5
    case olympiaSM3
    case remingtonQuiet

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .underwoodNo5: return "Underwood No. 5 (Heavy)"
        case .olympiaSM3: return "Olympia SM3 (Crisp)"
        case .remingtonQuiet: return "Remington Quiet-Riter"
        }
    }

    public var description: String {
        switch self {
        case .underwoodNo5: return "Deep iron frame clack & resonant brass bell"
        case .olympiaSM3: return "Snappy German escapement & bright platen strike"
        case .remingtonQuiet: return "Softened rubber roller & muted keybar thud"
        }
    }
}

public enum RibbonColor: String, Codable, CaseIterable, Identifiable, Sendable {
    case blackInk
    case redInk

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .blackInk: return "Black Ribbon"
        case .redInk: return "Red Ribbon"
        }
    }
}

public enum NoteSortOrder: String, Codable, CaseIterable, Identifiable, Sendable {
    case dateEdited
    case dateCreated
    case title

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .dateEdited: return "Date Edited"
        case .dateCreated: return "Date Created"
        case .title: return "Title"
        }
    }
}

public struct TypewriterNote: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var folderID: UUID?
    public var title: String
    public var plainText: String
    public var rtfData: Data?
    public var isPinned: Bool
    public var isLocked: Bool
    public var isTrashed: Bool
    public var trashedAt: Date?
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        folderID: UUID? = nil,
        title: String = "",
        plainText: String = "",
        rtfData: Data? = nil,
        isPinned: Bool = false,
        isLocked: Bool = false,
        isTrashed: Bool = false,
        trashedAt: Date? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.folderID = folderID
        self.title = title
        self.plainText = plainText
        self.rtfData = rtfData
        self.isPinned = isPinned
        self.isLocked = isLocked
        self.isTrashed = isTrashed
        self.trashedAt = trashedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        let firstLine = plainText
            .split(separator: "\n", omittingEmptySubsequences: true)
            .first
            .map { String($0).trimmingCharacters(in: .whitespaces) } ?? ""
        return firstLine.isEmpty ? "Untitled Sheet" : String(firstLine.prefix(60))
    }

    public var previewSnippet: String {
        if isLocked {
            return "Sheet locked — enter passcode to view"
        }
        let lines = plainText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let candidateLines: [String]
        if trimmedTitle.isEmpty {
            candidateLines = Array(lines.dropFirst())
        } else {
            candidateLines = lines
        }
        let joined = candidateLines.prefix(2).joined(separator: " ")
        return joined.isEmpty ? "No additional text" : String(joined.prefix(140))
    }

    public var extractedTags: [String] {
        NoteStatistics.extractTags(from: plainText)
    }
}

public struct AppSettings: Codable, Equatable, Sendable {
    public var soundEnabled: Bool
    public var soundVolume: Double
    public var soundProfile: SoundProfile
    public var paperStyle: PaperStyle
    public var fontChoice: TypewriterFontChoice
    public var fontSize: Double
    public var marginColumn: Int
    public var typewriterScrolling: Bool
    public var puristMode: Bool
    public var showMarginRule: Bool
    public var showCarriageRuler: Bool
    public var carriageAnimationEnabled: Bool
    public var spellCheckEnabled: Bool
    public var sortOrder: NoteSortOrder
    public var lockPasscodeHash: String?

    public init(
        soundEnabled: Bool = true,
        soundVolume: Double = 0.78,
        soundProfile: SoundProfile = .underwoodNo5,
        paperStyle: PaperStyle = .cottonIvory,
        fontChoice: TypewriterFontChoice = .americanTypewriter,
        fontSize: Double = 16,
        marginColumn: Int = 72,
        typewriterScrolling: Bool = false,
        puristMode: Bool = false,
        showMarginRule: Bool = true,
        showCarriageRuler: Bool = true,
        carriageAnimationEnabled: Bool = true,
        spellCheckEnabled: Bool = false,
        sortOrder: NoteSortOrder = .dateEdited,
        lockPasscodeHash: String? = nil
    ) {
        self.soundEnabled = soundEnabled
        self.soundVolume = soundVolume
        self.soundProfile = soundProfile
        self.paperStyle = paperStyle
        self.fontChoice = fontChoice
        self.fontSize = fontSize
        self.marginColumn = marginColumn
        self.typewriterScrolling = typewriterScrolling
        self.puristMode = puristMode
        self.showMarginRule = showMarginRule
        self.showCarriageRuler = showCarriageRuler
        self.carriageAnimationEnabled = carriageAnimationEnabled
        self.spellCheckEnabled = spellCheckEnabled
        self.sortOrder = sortOrder
        self.lockPasscodeHash = lockPasscodeHash
    }
}

public struct TypewriterLibrarySnapshot: Codable, Sendable {
    public var version: Int
    public var folders: [NoteFolder]
    public var notes: [TypewriterNote]
    public var settings: AppSettings

    public init(
        version: Int = 1,
        folders: [NoteFolder],
        notes: [TypewriterNote],
        settings: AppSettings
    ) {
        self.version = version
        self.folders = folders
        self.notes = notes
        self.settings = settings
    }
}
