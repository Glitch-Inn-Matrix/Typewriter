import Foundation
import Observation

@MainActor
@Observable
public final class NotesStore {
    public var folders: [NoteFolder] = []
    public var notes: [TypewriterNote] = []
    public var settings: AppSettings = AppSettings()

    public var sidebarSelection: SidebarSelection = .smart(.allNotes)
    public var selectedNoteID: UUID?
    public var searchQuery: String = ""
    public var selectedTagFilter: String?
    public var unlockedNoteIDs: Set<UUID> = []

    private let storageURL: URL
    private var saveTask: Task<Void, Never>?

    public init(storageURL: URL? = nil) {
        if let storageURL {
            self.storageURL = storageURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            let folderURL = appSupport.appendingPathComponent("TypewriterNotes", isDirectory: true)
            self.storageURL = folderURL.appendingPathComponent("library.json")
        }

        loadOrSeed()
        if selectedNoteID == nil {
            selectedNoteID = filteredNotes.first?.id
        }
    }

    // MARK: - Computed Queries

    public var allTags: [String] {
        var counts: [String: (display: String, count: Int)] = [:]
        for note in notes where !note.isTrashed && !note.isLocked {
            for tag in note.extractedTags {
                let key = tag.lowercased()
                let existing = counts[key]
                counts[key] = (existing?.display ?? tag, (existing?.count ?? 0) + 1)
            }
        }
        return counts.values
            .sorted { $0.count == $1.count ? $0.display.localizedCaseInsensitiveCompare($1.display) == .orderedAscending : $0.count > $1.count }
            .map(\.display)
    }

    public var filteredNotes: [TypewriterNote] {
        let base: [TypewriterNote]
        switch sidebarSelection {
        case .smart(.allNotes):
            base = notes.filter { !$0.isTrashed }
        case .smart(.pinned):
            base = notes.filter { !$0.isTrashed && $0.isPinned }
        case .smart(.trash):
            base = notes.filter { $0.isTrashed }
        case .folder(let folderID):
            base = notes.filter { !$0.isTrashed && $0.folderID == folderID }
        }

        let tagFiltered: [TypewriterNote]
        if let tag = selectedTagFilter, !tag.isEmpty {
            tagFiltered = base.filter { note in
                !note.isLocked && note.extractedTags.contains { $0.caseInsensitiveCompare(tag) == .orderedSame }
            }
        } else {
            tagFiltered = base
        }

        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let searched: [TypewriterNote]
        if query.isEmpty {
            searched = tagFiltered
        } else {
            searched = tagFiltered.filter { note in
                if note.displayTitle.localizedCaseInsensitiveContains(query) {
                    return true
                }
                if !note.isLocked && note.plainText.localizedCaseInsensitiveContains(query) {
                    return true
                }
                return false
            }
        }

        return sortNotes(searched)
    }

    public var pinnedNotesInCurrentView: [TypewriterNote] {
        guard sidebarSelection != .smart(.trash) else { return [] }
        return filteredNotes.filter(\.isPinned)
    }

    public var unpinnedNotesInCurrentView: [TypewriterNote] {
        guard sidebarSelection != .smart(.trash) else { return filteredNotes }
        return filteredNotes.filter { !$0.isPinned }
    }

    public var selectedNote: TypewriterNote? {
        guard let id = selectedNoteID else { return nil }
        return notes.first { $0.id == id }
    }

    public func isNoteUnlocked(_ note: TypewriterNote) -> Bool {
        let locked = notes.first(where: { $0.id == note.id })?.isLocked ?? note.isLocked
        return !locked || unlockedNoteIDs.contains(note.id)
    }

    public func count(for smartFolder: SmartFolder) -> Int {
        switch smartFolder {
        case .allNotes:
            return notes.filter { !$0.isTrashed }.count
        case .pinned:
            return notes.filter { !$0.isTrashed && $0.isPinned }.count
        case .trash:
            return notes.filter { $0.isTrashed }.count
        }
    }

    public func count(forFolder folderID: UUID) -> Int {
        notes.filter { !$0.isTrashed && $0.folderID == folderID }.count
    }

    public func folder(for note: TypewriterNote) -> NoteFolder? {
        guard let fid = note.folderID else { return nil }
        return folders.first { $0.id == fid }
    }

    private func sortNotes(_ list: [TypewriterNote]) -> [TypewriterNote] {
        list.sorted { lhs, rhs in
            if sidebarSelection != .smart(.trash), lhs.isPinned != rhs.isPinned {
                return lhs.isPinned && !rhs.isPinned
            }
            switch settings.sortOrder {
            case .dateEdited:
                return lhs.updatedAt > rhs.updatedAt
            case .dateCreated:
                return lhs.createdAt > rhs.createdAt
            case .title:
                return lhs.displayTitle.localizedCaseInsensitiveCompare(rhs.displayTitle) == .orderedAscending
            }
        }
    }

    // MARK: - Folder Operations

    @discardableResult
    public func createFolder(name: String, iconName: String = "folder", colorTag: FolderColor = .brass) -> NoteFolder {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let folder = NoteFolder(
            name: trimmed.isEmpty ? "Untitled Drawer" : trimmed,
            iconName: iconName,
            colorTag: colorTag,
            sortOrder: (folders.map(\.sortOrder).max() ?? -1) + 1
        )
        folders.append(folder)
        sidebarSelection = .folder(folder.id)
        scheduleSave()
        return folder
    }

    public func updateFolder(_ folderID: UUID, name: String, iconName: String, colorTag: FolderColor) {
        guard let index = folders.firstIndex(where: { $0.id == folderID }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        folders[index].name = trimmed.isEmpty ? folders[index].name : trimmed
        folders[index].iconName = iconName
        folders[index].colorTag = colorTag
        scheduleSave()
    }

    public func deleteFolder(_ folderID: UUID, trashContainedNotes: Bool = true) {
        folders.removeAll { $0.id == folderID }
        let now = Date()
        for idx in notes.indices where notes[idx].folderID == folderID {
            notes[idx].folderID = nil
            if trashContainedNotes && !notes[idx].isTrashed {
                notes[idx].isTrashed = true
                notes[idx].isPinned = false
                notes[idx].trashedAt = now
            }
        }
        if sidebarSelection == .folder(folderID) {
            sidebarSelection = .smart(.allNotes)
        }
        if let selectedID = selectedNoteID, !filteredNotes.contains(where: { $0.id == selectedID }) {
            selectedNoteID = filteredNotes.first?.id
        }
        scheduleSave()
    }

    // MARK: - Note Operations

    @discardableResult
    public func createNote(title: String = "", plainText: String = "", inFolder explicitFolderID: UUID? = nil) -> TypewriterNote {
        let targetFolderID: UUID?
        if let explicitFolderID {
            targetFolderID = explicitFolderID
        } else if case .folder(let currentFolderID) = sidebarSelection {
            targetFolderID = currentFolderID
        } else {
            targetFolderID = nil
        }

        if sidebarSelection == .smart(.trash) {
            sidebarSelection = .smart(.allNotes)
        }

        let now = Date()
        let note = TypewriterNote(
            folderID: targetFolderID,
            title: title,
            plainText: plainText,
            isPinned: sidebarSelection == .smart(.pinned),
            createdAt: now,
            updatedAt: now
        )
        notes.insert(note, at: 0)
        selectedNoteID = note.id
        scheduleSave()
        return note
    }

    public func updateNoteContent(id: UUID, title: String? = nil, plainText: String, rtfData: Data?) {
        guard let index = notes.firstIndex(where: { $0.id == id }) else { return }
        var changed = false
        if let title, notes[index].title != title {
            notes[index].title = title
            changed = true
        }
        if notes[index].plainText != plainText || notes[index].rtfData != rtfData {
            notes[index].plainText = plainText
            notes[index].rtfData = rtfData
            changed = true
        }
        if changed {
            notes[index].updatedAt = Date()
            scheduleSave()
        }
    }

    public func updateNoteTitle(id: UUID, title: String) {
        guard let index = notes.firstIndex(where: { $0.id == id }) else { return }
        if notes[index].title != title {
            notes[index].title = title
            notes[index].updatedAt = Date()
            scheduleSave()
        }
    }

    public func togglePin(_ noteID: UUID) {
        guard let index = notes.firstIndex(where: { $0.id == noteID }) else { return }
        guard !notes[index].isTrashed else { return }
        notes[index].isPinned.toggle()
        notes[index].updatedAt = Date()
        scheduleSave()
    }

    public func moveNote(_ noteID: UUID, toFolder folderID: UUID?) {
        guard let index = notes.firstIndex(where: { $0.id == noteID }) else { return }
        notes[index].folderID = folderID
        if notes[index].isTrashed {
            notes[index].isTrashed = false
            notes[index].trashedAt = nil
        }
        notes[index].updatedAt = Date()
        scheduleSave()
    }

    @discardableResult
    public func duplicateNote(_ noteID: UUID) -> TypewriterNote? {
        guard let original = notes.first(where: { $0.id == noteID }) else { return nil }
        let now = Date()
        let copy = TypewriterNote(
            folderID: original.folderID,
            title: original.displayTitle + " (Copy)",
            plainText: original.plainText,
            rtfData: original.rtfData,
            isPinned: false,
            isLocked: false,
            isTrashed: false,
            createdAt: now,
            updatedAt: now
        )
        notes.insert(copy, at: 0)
        selectedNoteID = copy.id
        scheduleSave()
        return copy
    }

    public func moveNoteToTrash(_ noteID: UUID) {
        guard let index = notes.firstIndex(where: { $0.id == noteID }) else { return }
        notes[index].isTrashed = true
        notes[index].isPinned = false
        notes[index].trashedAt = Date()
        unlockedNoteIDs.remove(noteID)
        if selectedNoteID == noteID {
            selectedNoteID = filteredNotes.first?.id
        }
        scheduleSave()
    }

    public func restoreNote(_ noteID: UUID) {
        guard let index = notes.firstIndex(where: { $0.id == noteID }) else { return }
        notes[index].isTrashed = false
        notes[index].trashedAt = nil
        notes[index].updatedAt = Date()
        if let fid = notes[index].folderID, !folders.contains(where: { $0.id == fid }) {
            notes[index].folderID = nil
        }
        if selectedNoteID == noteID && sidebarSelection == .smart(.trash) {
            selectedNoteID = filteredNotes.first?.id
        }
        scheduleSave()
    }

    public func deleteNotePermanently(_ noteID: UUID) {
        notes.removeAll { $0.id == noteID }
        unlockedNoteIDs.remove(noteID)
        if selectedNoteID == noteID {
            selectedNoteID = filteredNotes.first?.id
        }
        scheduleSave()
    }

    public func emptyTrash() {
        let trashedIDs = Set(notes.filter(\.isTrashed).map(\.id))
        notes.removeAll { $0.isTrashed }
        unlockedNoteIDs.subtract(trashedIDs)
        if let selectedNoteID, trashedIDs.contains(selectedNoteID) {
            self.selectedNoteID = filteredNotes.first?.id
        }
        scheduleSave()
    }

    // MARK: - Lock / Passcode

    public var hasPasscodeSet: Bool {
        !(settings.lockPasscodeHash ?? "").isEmpty
    }

    public func setPasscode(_ passcode: String) {
        settings.lockPasscodeHash = NoteStatistics.hashPasscode(passcode)
        scheduleSave()
    }

    public func verifyPasscode(_ passcode: String) -> Bool {
        guard let existing = settings.lockPasscodeHash, !existing.isEmpty else { return false }
        return NoteStatistics.hashPasscode(passcode) == existing
    }

    public func lockNote(_ noteID: UUID) {
        guard let index = notes.firstIndex(where: { $0.id == noteID }) else { return }
        notes[index].isLocked = true
        unlockedNoteIDs.remove(noteID)
        scheduleSave()
    }

    public func removeLockFromNote(_ noteID: UUID) {
        guard let index = notes.firstIndex(where: { $0.id == noteID }) else { return }
        notes[index].isLocked = false
        unlockedNoteIDs.remove(noteID)
        scheduleSave()
    }

    public func unlockNoteForSession(_ noteID: UUID, passcode: String) -> Bool {
        guard verifyPasscode(passcode) else { return false }
        unlockedNoteIDs.insert(noteID)
        return true
    }

    public func relockAllSessionNotes() {
        unlockedNoteIDs.removeAll()
    }

    // MARK: - Settings Update

    public func updateSettings(_ transform: (inout AppSettings) -> Void) {
        transform(&settings)
        scheduleSave()
    }

    // MARK: - Export Helpers

    public func markdownExport(for note: TypewriterNote) -> String {
        var output = "# \(note.displayTitle)\n\n"
        output += note.plainText
        return output
    }

    // MARK: - Persistence

    public func saveNow() {
        saveTask?.cancel()
        persistToDisk()
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            self?.persistToDisk()
        }
    }

    private func persistToDisk() {
        do {
            let directory = storageURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let snapshot = TypewriterLibrarySnapshot(
                folders: folders,
                notes: notes,
                settings: settings
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(snapshot)
            try data.write(to: storageURL, options: .atomic)
        } catch {
            // Keep running cleanly; surface errors via debug log if needed
            fputs("TypewriterNotes save error: \(error.localizedDescription)\n", stderr)
        }
    }

    private func loadOrSeed() {
        guard FileManager.default.fileExists(atPath: storageURL.path) else {
            seedInitialLibrary()
            persistToDisk()
            return
        }

        do {
            let data = try Data(contentsOf: storageURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let snapshot = try decoder.decode(TypewriterLibrarySnapshot.self, from: data)
            self.folders = snapshot.folders
            self.notes = snapshot.notes
            self.settings = snapshot.settings
        } catch {
            seedInitialLibrary()
        }
    }

    private func seedInitialLibrary() {
        let now = Date()
        let fJournal = NoteFolder(name: "Daily Journal", iconName: "book.closed", colorTag: .brass, createdAt: now, sortOrder: 0)
        let fCorrespondence = NoteFolder(name: "Correspondence", iconName: "envelope", colorTag: .burgundy, createdAt: now, sortOrder: 1)
        let fManuscripts = NoteFolder(name: "Manuscripts", iconName: "doc.text", colorTag: .olive, createdAt: now, sortOrder: 2)
        let fFieldNotes = NoteFolder(name: "Field Notes", iconName: "pencil.and.outline", colorTag: .sepia, createdAt: now, sortOrder: 3)

        self.folders = [fJournal, fCorrespondence, fManuscripts, fFieldNotes]

        let welcomeNote = TypewriterNote(
            folderID: fJournal.id,
            title: "Welcome to Typewriter Notes",
            plainText: """
            Every keystroke strikes the cotton page with mechanical precision.

            ESSENTIAL FEATURES AT YOUR FINGERTIPS:
            ☐ Switch between Black and Red Ribbon ink in the brass toolbar
            ☐ Listen for the margin bell chime when reaching column 72
            ☐ Organize sheets into vintage drawers (folders) on the left
            ☐ Pin important pages, lock private drafts, or search by #tag

            TRY THESE CONTROLS:
            • Command + N — Insert a fresh sheet of cotton paper
            • Command + Shift + L — Insert an interactive checklist box
            • Command + Shift + R — Toggle Red / Black typewriter ribbon
            • Command + F — Search inside the current sheet
            • Purist Mode — Disable Backspace in settings for true draft discipline

            #welcome #typewriter #guide
            """,
            isPinned: true,
            createdAt: now.addingTimeInterval(-3600),
            updatedAt: now.addingTimeInterval(-120)
        )

        let letterNote = TypewriterNote(
            folderID: fCorrespondence.id,
            title: "Letter from the Desk",
            plainText: """
            December 5, 2026

            Dear Reader,

            There is a quiet clarity that arrives only when the distractions fade and a single sheet of paper sits beneath the platen. You hear the rhythmic clack of the typebars, the crisp ratchet of the carriage return, and the brass bell reminding you that a line is nearing its edge.

            Write slowly. Think clearly. Keep your pages organized.

            Yours truly,
            The Underwood Desk
            #correspondence #draft
            """,
            isPinned: false,
            createdAt: now.addingTimeInterval(-86400),
            updatedAt: now.addingTimeInterval(-7200)
        )

        let chapterNote = TypewriterNote(
            folderID: fManuscripts.id,
            title: "Chapter I — Rain on the Study Window",
            plainText: """
            The desk lamp cast an amber pool across the walnut blotter. Outside, rain tapped against the glass in uneven triplets while the ribbon spool turned a fraction of an inch with every letter.

            NOTES FOR REVISION:
            ☑ Establish the brass clock on the mantelpiece
            ☐ Expand the train station arrival scene
            ☐ Check historic Underwood No. 5 carriage width (80 columns)

            #manuscript #chapter1
            """,
            isPinned: false,
            createdAt: now.addingTimeInterval(-172800),
            updatedAt: now.addingTimeInterval(-28800)
        )

        self.notes = [welcomeNote, letterNote, chapterNote]
        self.settings = AppSettings()
    }
}
