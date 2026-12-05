import Foundation
import Testing
@testable import TypewriterNotesCore

@Suite("TypewriterNotes Core Tests")
struct TypewriterNotesTests {
    private func makeTempStorageURL() -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TypewriterNotesTests-\(UUID().uuidString)", isDirectory: true)
        return dir.appendingPathComponent("library.json")
    }

    @Test("Store seeds initial folders and notes and persists across reloads")
    @MainActor
    func storeSeedingAndPersistence() throws {
        let url = makeTempStorageURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let store = NotesStore(storageURL: url)
        #expect(store.folders.count == 4)
        #expect(store.notes.count == 3)

        let customFolder = store.createFolder(name: "Screenplays", iconName: "doc.text", colorTag: .burgundy)
        let createdNote = store.createNote(title: "Scene One", plainText: "INT. STUDY - NIGHT #script", inFolder: customFolder.id)
        store.togglePin(createdNote.id)
        store.saveNow()

        let reloaded = NotesStore(storageURL: url)
        #expect(reloaded.folders.contains { $0.id == customFolder.id && $0.name == "Screenplays" })
        let fetched = reloaded.notes.first { $0.id == createdNote.id }
        #expect(fetched?.title == "Scene One")
        #expect(fetched?.isPinned == true)
        #expect(fetched?.folderID == customFolder.id)
    }

    @Test("Folder deletion handles trashing or keeping notes")
    @MainActor
    func folderDeletion() {
        let url = makeTempStorageURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let store = NotesStore(storageURL: url)
        let folderA = store.createFolder(name: "Drawer A")
        let noteA = store.createNote(title: "Alpha", plainText: "Body A", inFolder: folderA.id)

        store.deleteFolder(folderA.id, trashContainedNotes: true)
        #expect(!store.folders.contains { $0.id == folderA.id })
        #expect(store.notes.first { $0.id == noteA.id }?.isTrashed == true)

        store.restoreNote(noteA.id)
        #expect(store.notes.first { $0.id == noteA.id }?.isTrashed == false)
        #expect(store.notes.first { $0.id == noteA.id }?.folderID == nil)

        let folderB = store.createFolder(name: "Drawer B")
        let noteB = store.createNote(title: "Beta", plainText: "Body B", inFolder: folderB.id)
        store.deleteFolder(folderB.id, trashContainedNotes: false)
        #expect(store.notes.first { $0.id == noteB.id }?.isTrashed == false)
        #expect(store.notes.first { $0.id == noteB.id }?.folderID == nil)
    }

    @Test("Search, tags, pinning, and trash lifecycle work as expected")
    @MainActor
    func searchTagsAndTrashLifecycle() {
        let url = makeTempStorageURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let store = NotesStore(storageURL: url)
        let note = store.createNote(title: "Midnight Dispatch", plainText: "Typewriter clack #journal #urgent")
        store.sidebarSelection = .smart(.allNotes)
        store.searchQuery = "Dispatch"
        #expect(store.filteredNotes.contains { $0.id == note.id })

        store.searchQuery = ""
        store.selectedTagFilter = "urgent"
        #expect(store.filteredNotes.count == 1)
        #expect(store.filteredNotes.first?.id == note.id)

        store.selectedTagFilter = nil
        store.moveNoteToTrash(note.id)
        #expect(store.count(for: .trash) == 1)
        store.emptyTrash()
        #expect(store.count(for: .trash) == 0)
        #expect(!store.notes.contains { $0.id == note.id })
    }

    @Test("Passcode locking and unlocking protect note access")
    @MainActor
    func passcodeLocking() {
        let url = makeTempStorageURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let store = NotesStore(storageURL: url)
        let secret = store.createNote(title: "Confidential", plainText: "Top secret draft")
        store.setPasscode("1925")
        store.lockNote(secret.id)

        let lockedNote = store.notes.first { $0.id == secret.id }!
        #expect(lockedNote.isLocked == true)
        #expect(store.isNoteUnlocked(lockedNote) == false)
        #expect(store.unlockNoteForSession(secret.id, passcode: "0000") == false)
        #expect(store.unlockNoteForSession(secret.id, passcode: "1925") == true)
        #expect(store.isNoteUnlocked(lockedNote) == true)

        store.relockAllSessionNotes()
        #expect(store.isNoteUnlocked(lockedNote) == false)
    }

    @Test("Cursor line/column and tag extraction compute accurately")
    func statisticsAccuracy() {
        let sample = "First line\nSecond\tline #draft #vintage\nEnd"
        let endPos = NoteStatistics.cursorPosition(in: sample, utf16Offset: (sample as NSString).length)
        #expect(endPos.line == 3)
        #expect(endPos.column == 4)

        let line2Pos = NoteStatistics.cursorPosition(in: sample, utf16Offset: 18) // after "First line\nSecond\t"
        #expect(line2Pos.line == 2)
        #expect(line2Pos.column == 11) // 6 chars + 4 spaces for tab + 1

        let tags = NoteStatistics.extractTags(from: "# Heading ignored\nHello #Typewriter and #notes_app!")
        #expect(tags == ["Typewriter", "notes_app"])
    }

    @Test("Procedural sound synthesizer produces valid non-silent PCM buffers")
    func soundSynthesisValidity() {
        let events: [TypewriterSoundEvent] = [
            .keyStrike, .spacebar, .backspace, .carriageReturn, .marginBell, .tabStop, .paperFeed
        ]
        for profile in SoundProfile.allCases {
            for event in events {
                let samples = TypewriterSoundSynthesis.synthesizeSamples(event: event, profile: profile, variant: 1)
                #expect(!samples.isEmpty)
                #expect(samples.allSatisfy { $0.isFinite && abs($0) <= 1.0 })
                let peak = samples.map { abs($0) }.max() ?? 0
                #expect(peak > 0.05)

                let buffer = TypewriterSoundSynthesis.makeBuffer(event: event, profile: profile, variant: 1)
                #expect(buffer != nil)
                #expect(Int(buffer?.frameLength ?? 0) == samples.count)
            }
        }
    }
}
