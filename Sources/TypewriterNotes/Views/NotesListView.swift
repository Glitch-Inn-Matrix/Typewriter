import SwiftUI
import TypewriterNotesCore

public struct NotesListView: View {
    @Bindable var store: NotesStore
    @Binding var showingPasscodeSheet: Bool
    @LocalState private var confirmEmptyTrash = false

    public init(store: NotesStore, showingPasscodeSheet: Binding<Bool>) {
        self.store = store
        self._showingPasscodeSheet = showingPasscodeSheet
    }

    private var currentHeaderTitle: String {
        switch store.sidebarSelection {
        case .smart(let smart):
            return smart.title
        case .folder(let fid):
            return store.folders.first(where: { $0.id == fid })?.name ?? "Drawer"
        }
    }

    private var isViewingTrash: Bool {
        store.sidebarSelection == .smart(.trash)
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Drawer Index Header
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(currentHeaderTitle)
                        .font(VintageTheme.swiftUIFont(choice: .americanTypewriter, size: 16, weight: .bold))
                        .foregroundStyle(VintageTheme.creamText)
                        .lineLimit(1)

                    Text("\(store.filteredNotes.count) \(store.filteredNotes.count == 1 ? "SHEET" : "SHEETS")")
                        .font(VintageTheme.swiftUIFont(choice: .courier, size: 10, weight: .semibold))
                        .tracking(1.0)
                        .foregroundStyle(VintageTheme.warmMutedText)
                }

                Spacer()

                Menu {
                    ForEach(NoteSortOrder.allCases) { order in
                        Button {
                            store.updateSettings { $0.sortOrder = order }
                        } label: {
                            HStack {
                                Text(order.displayName)
                                if store.settings.sortOrder == order {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(VintageTheme.warmMutedText)
                        .frame(width: 26, height: 26)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(VintageTheme.cardSurface)
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(VintageTheme.hardwareBorder, lineWidth: 1))
                        )
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .help("Sort Sheets")

                if isViewingTrash {
                    Button {
                        confirmEmptyTrash = true
                    } label: {
                        Image(systemName: "trash.slash")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(VintageTheme.ribbonRedAccent)
                            .frame(width: 26, height: 26)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(VintageTheme.cardSurface)
                                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(VintageTheme.hardwareBorder, lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(store.filteredNotes.isEmpty)
                    .help("Empty Recently Deleted")
                } else {
                    Button {
                        store.createNote()
                        TypewriterSoundEngine.shared.play(.paperFeed)
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(VintageTheme.cabinetSidebarBg)
                            .frame(width: 28, height: 26)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(VintageTheme.agedBrass)
                            )
                    }
                    .buttonStyle(.plain)
                    .help("Insert Fresh Sheet (⌘N)")
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 10)

            // Search Bar
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12))
                    .foregroundStyle(VintageTheme.warmMutedText)
                TextField("Search index cards...", text: $store.searchQuery)
                    .textFieldStyle(.plain)
                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 12.5))
                    .foregroundStyle(VintageTheme.creamText)

                if !store.searchQuery.isEmpty {
                    Button {
                        store.searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(VintageTheme.warmMutedText)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(VintageTheme.cabinetSidebarBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(VintageTheme.hardwareBorder, lineWidth: 1)
                    )
            )
            .padding(.horizontal, 12)
            .padding(.bottom, 8)

            if let activeTag = store.selectedTagFilter {
                HStack(spacing: 6) {
                    Text("FILTERED BY #\(activeTag.uppercased())")
                        .font(VintageTheme.swiftUIFont(choice: .courier, size: 10, weight: .bold))
                        .foregroundStyle(VintageTheme.brightBrass)
                    Spacer()
                    Button("Clear") {
                        store.selectedTagFilter = nil
                    }
                    .buttonStyle(.plain)
                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 10.5))
                    .foregroundStyle(VintageTheme.warmMutedText)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
            }

            Rectangle()
                .fill(VintageTheme.hardwareBorder)
                .frame(height: 1)

            // Index Card List
            if store.filteredNotes.isEmpty {
                emptyListView
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        let pinned = store.pinnedNotesInCurrentView
                        let unpinned = store.unpinnedNotesInCurrentView

                        if !pinned.isEmpty {
                            sectionLabel("PINNED SHEETS")
                            ForEach(pinned) { note in
                                noteCard(note)
                            }
                        }

                        if !unpinned.isEmpty {
                            if !pinned.isEmpty {
                                sectionLabel("SHEETS")
                                    .padding(.top, 4)
                            }
                            ForEach(unpinned) { note in
                                noteCard(note)
                            }
                        }
                    }
                    .padding(10)
                }
            }
        }
        .background(VintageTheme.indexDrawerBg)
        .alert("Empty Recently Deleted?", isPresented: $confirmEmptyTrash) {
            Button("Delete All Permanently", role: .destructive) {
                store.emptyTrash()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All sheets in Recently Deleted will be permanently destroyed. This cannot be undone.")
        }
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(VintageTheme.swiftUIFont(choice: .courier, size: 10, weight: .bold))
            .tracking(1.2)
            .foregroundStyle(VintageTheme.agedBrass.opacity(0.85))
            .padding(.horizontal, 4)
    }

    private func noteCard(_ note: TypewriterNote) -> some View {
        let isSelected = store.selectedNoteID == note.id
        let folder = store.folder(for: note)

        return Button {
            if store.selectedNoteID != note.id {
                store.selectedNoteID = note.id
                TypewriterSoundEngine.shared.play(.paperFeed)
            }
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    if note.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(VintageTheme.agedBrass)
                    }
                    if note.isLocked {
                        Image(systemName: store.isNoteUnlocked(note) ? "lock.open.fill" : "lock.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(VintageTheme.brightBrass)
                    }

                    Text(note.displayTitle)
                        .font(VintageTheme.swiftUIFont(choice: .americanTypewriter, size: 13.5, weight: .bold))
                        .foregroundStyle(isSelected ? VintageTheme.creamText : VintageTheme.creamText.opacity(0.92))
                        .lineLimit(1)

                    Spacer()
                }

                Text(note.previewSnippet)
                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 11.5))
                    .foregroundStyle(VintageTheme.warmMutedText)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 8) {
                    Text(relativeStamp(note.updatedAt))
                        .font(VintageTheme.swiftUIFont(choice: .courier, size: 10))
                        .foregroundStyle(VintageTheme.subtleText)

                    if let folder, case .smart = store.sidebarSelection {
                        HStack(spacing: 3) {
                            Circle()
                                .fill(folder.colorTag.color)
                                .frame(width: 6, height: 6)
                            Text(folder.name)
                                .font(VintageTheme.swiftUIFont(choice: .courier, size: 10))
                                .foregroundStyle(VintageTheme.warmMutedText)
                                .lineLimit(1)
                        }
                    }

                    Spacer()

                    if !note.isLocked || store.isNoteUnlocked(note) {
                        Text("\(NoteStatistics.wordCount(in: note.plainText))w")
                            .font(VintageTheme.swiftUIFont(choice: .courier, size: 10))
                            .foregroundStyle(VintageTheme.subtleText)
                    }
                }
                .padding(.top, 2)
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isSelected ? VintageTheme.cardSelectedSurface : VintageTheme.cardSurface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(isSelected ? VintageTheme.agedBrass : VintageTheme.hardwareBorder, lineWidth: isSelected ? 1.2 : 1)
                    )
            )
            .overlay(alignment: .leading) {
                if isSelected {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(VintageTheme.agedBrass)
                        .frame(width: 3)
                        .padding(.vertical, 5)
                        .padding(.leading, 1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .draggable(note.id.uuidString)
        .contextMenu {
            if note.isTrashed {
                Button("Restore Sheet") {
                    store.restoreNote(note.id)
                    TypewriterSoundEngine.shared.play(.paperFeed)
                }
                Divider()
                Button("Delete Permanently", role: .destructive) {
                    store.deleteNotePermanently(note.id)
                }
            } else {
                Button(note.isPinned ? "Unpin Sheet" : "Pin Sheet") {
                    store.togglePin(note.id)
                }
                Button("Duplicate Sheet") {
                    store.duplicateNote(note.id)
                    TypewriterSoundEngine.shared.play(.paperFeed)
                }

                Menu("Move to Drawer") {
                    Button("All Notes (Unfiled)") {
                        store.moveNote(note.id, toFolder: nil)
                    }
                    Divider()
                    ForEach(store.folders) { folder in
                        Button(folder.name) {
                            store.moveNote(note.id, toFolder: folder.id)
                        }
                    }
                }

                Button(note.isLocked ? "Remove Lock" : "Lock Sheet") {
                    if note.isLocked {
                        if store.isNoteUnlocked(note) {
                            store.removeLockFromNote(note.id)
                        }
                    } else if store.hasPasscodeSet {
                        store.lockNote(note.id)
                    } else {
                        store.selectedNoteID = note.id
                        showingPasscodeSheet = true
                    }
                }

                Divider()
                Button("Move to Recently Deleted", role: .destructive) {
                    store.moveNoteToTrash(note.id)
                }
            }
        }
    }

    private var emptyListView: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: isViewingTrash ? "trash" : "doc.text")
                .font(.system(size: 28))
                .foregroundStyle(VintageTheme.subtleText)
            Text(isViewingTrash ? "Trash is empty" : "No sheets found")
                .font(VintageTheme.swiftUIFont(choice: .americanTypewriter, size: 14, weight: .semibold))
                .foregroundStyle(VintageTheme.warmMutedText)
            if !isViewingTrash && store.searchQuery.isEmpty {
                Button("Insert Fresh Sheet") {
                    store.createNote()
                    TypewriterSoundEngine.shared.play(.paperFeed)
                }
                .buttonStyle(.borderedProminent)
                .tint(VintageTheme.agedBrass)
                .controlSize(.small)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding()
    }

    private func relativeStamp(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            let f = DateFormatter()
            f.timeStyle = .short
            return f.string(from: date)
        } else if calendar.isDateInYesterday(date) {
            return "Yesterday"
        } else {
            let f = DateFormatter()
            f.dateFormat = "MMM d, yyyy"
            return f.string(from: date)
        }
    }
}
