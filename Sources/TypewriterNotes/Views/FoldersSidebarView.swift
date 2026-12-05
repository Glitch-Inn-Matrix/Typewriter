import SwiftUI
import TypewriterNotesCore

public struct FoldersSidebarView: View {
    @Bindable var store: NotesStore
    @LocalState private var showingNewFolderSheet = false
    @LocalState private var editingFolder: NoteFolder?
    @LocalState private var folderPendingDelete: NoteFolder?

    public init(store: NotesStore) {
        self.store = store
    }

    public var body: some View {
        VStack(spacing: 0) {
            // App Brass Nameplate Header
            HStack(spacing: 8) {
                Image(systemName: "keyboard.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(VintageTheme.agedBrass)
                Text("FILING CABINET")
                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 11.5, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(VintageTheme.creamText)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 34)
            .padding(.bottom, 10)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Smart Folders
                    VStack(alignment: .leading, spacing: 4) {
                        sectionHeader("ARCHIVE")
                        ForEach(SmartFolder.allCases) { smart in
                            sidebarRow(
                                title: smart.title,
                                systemImage: smart.systemImage,
                                iconColor: smart == .trash ? VintageTheme.ribbonRedAccent : VintageTheme.agedBrass,
                                count: store.count(for: smart),
                                isSelected: store.sidebarSelection == .smart(smart)
                            ) {
                                store.sidebarSelection = .smart(smart)
                                store.selectedTagFilter = nil
                                ensureValidNoteSelection()
                            }
                        }
                    }

                    // User Folders (Drawers)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            sectionHeader("DRAWERS")
                            Spacer()
                            Button {
                                showingNewFolderSheet = true
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(VintageTheme.agedBrass)
                            }
                            .buttonStyle(.plain)
                            .help("Create New Drawer (⇧⌘N)")
                            .padding(.trailing, 14)
                        }

                        if store.folders.isEmpty {
                            Text("No custom drawers yet")
                                .font(VintageTheme.swiftUIFont(choice: .courier, size: 11.5))
                                .foregroundStyle(VintageTheme.subtleText)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 6)
                        } else {
                            ForEach(store.folders) { folder in
                                sidebarRow(
                                    title: folder.name,
                                    systemImage: folder.iconName,
                                    iconColor: folder.colorTag.color,
                                    count: store.count(forFolder: folder.id),
                                    isSelected: store.sidebarSelection == .folder(folder.id)
                                ) {
                                    store.sidebarSelection = .folder(folder.id)
                                    store.selectedTagFilter = nil
                                    ensureValidNoteSelection()
                                }
                                .dropDestination(for: String.self) { items, _ in
                                    var moved = false
                                    for raw in items {
                                        if let noteID = UUID(uuidString: raw) {
                                            store.moveNote(noteID, toFolder: folder.id)
                                            moved = true
                                        }
                                    }
                                    if moved {
                                        TypewriterSoundEngine.shared.play(.paperFeed)
                                    }
                                    return moved
                                }
                                .contextMenu {
                                    Button("New Sheet in \"\(folder.name)\"") {
                                        store.createNote(inFolder: folder.id)
                                        TypewriterSoundEngine.shared.play(.paperFeed)
                                    }
                                    Button("Edit Drawer...") {
                                        editingFolder = folder
                                    }
                                    Divider()
                                    Button("Delete Drawer", role: .destructive) {
                                        folderPendingDelete = folder
                                    }
                                }
                            }
                        }
                    }

                    // Extracted #Tags Shelf
                    if !store.allTags.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                sectionHeader("TAGS")
                                Spacer()
                                if store.selectedTagFilter != nil {
                                    Button("Clear") {
                                        store.selectedTagFilter = nil
                                    }
                                    .buttonStyle(.plain)
                                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 10.5))
                                    .foregroundStyle(VintageTheme.agedBrass)
                                    .padding(.trailing, 14)
                                }
                            }

                            FlowTagsLayout(spacing: 6) {
                                ForEach(store.allTags, id: \.self) { tag in
                                    let active = store.selectedTagFilter?.caseInsensitiveCompare(tag) == .orderedSame
                                    Button {
                                        store.selectedTagFilter = active ? nil : tag
                                        ensureValidNoteSelection()
                                    } label: {
                                        Text("#\(tag)")
                                            .font(VintageTheme.swiftUIFont(choice: .courier, size: 11, weight: .medium))
                                            .foregroundStyle(active ? VintageTheme.cabinetSidebarBg : VintageTheme.creamText)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(
                                                RoundedRectangle(cornerRadius: 4)
                                                    .fill(active ? VintageTheme.agedBrass : VintageTheme.cardSurface)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 4)
                                                            .stroke(active ? VintageTheme.brightBrass : VintageTheme.hardwareBorder, lineWidth: 1)
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 14)
                        }
                    }
                }
                .padding(.vertical, 6)
            }

            // Bottom New Drawer Bar
            HStack {
                Button {
                    showingNewFolderSheet = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "folder.badge.plus")
                        Text("New Drawer")
                            .font(VintageTheme.swiftUIFont(choice: .courier, size: 12, weight: .semibold))
                    }
                    .foregroundStyle(VintageTheme.agedBrass)
                }
                .buttonStyle(.plain)

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(VintageTheme.cabinetSidebarBg.ignoresSafeArea())
            .overlay(
                Rectangle()
                    .fill(VintageTheme.hardwareBorder)
                    .frame(height: 1),
                alignment: .top
            )
        }
        .background(VintageTheme.cabinetSidebarBg.ignoresSafeArea())
        .sheet(isPresented: $showingNewFolderSheet) {
            FolderEditorSheet(mode: .create) { name, icon, color in
                store.createFolder(name: name, iconName: icon, colorTag: color)
                TypewriterSoundEngine.shared.play(.tabStop)
            }
        }
        .sheet(item: $editingFolder) { folder in
            FolderEditorSheet(mode: .edit(folder)) { name, icon, color in
                store.updateFolder(folder.id, name: name, iconName: icon, colorTag: color)
            }
        }
        .alert(
            "Delete Drawer?",
            isPresented: Binding(
                get: { folderPendingDelete != nil },
                set: { if !$0 { folderPendingDelete = nil } }
            ),
            presenting: folderPendingDelete
        ) { folder in
            Button("Move Sheets to Trash", role: .destructive) {
                store.deleteFolder(folder.id, trashContainedNotes: true)
                folderPendingDelete = nil
            }
            Button("Keep Sheets in All Notes") {
                store.deleteFolder(folder.id, trashContainedNotes: false)
                folderPendingDelete = nil
            }
            Button("Cancel", role: .cancel) {
                folderPendingDelete = nil
            }
        } message: { folder in
            Text("Choose what to do with sheets stored inside \"\(folder.name)\".")
        }
    }

    private func ensureValidNoteSelection() {
        if let selected = store.selectedNoteID, store.filteredNotes.contains(where: { $0.id == selected }) {
            return
        }
        store.selectedNoteID = store.filteredNotes.first?.id
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(VintageTheme.swiftUIFont(choice: .courier, size: 10, weight: .bold))
            .tracking(1.4)
            .foregroundStyle(VintageTheme.warmMutedText)
            .padding(.horizontal, 16)
            .padding(.bottom, 2)
    }

    private func sidebarRow(
        title: String,
        systemImage: String,
        iconColor: Color,
        count: Int,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: systemImage)
                    .font(.system(size: 13))
                    .foregroundStyle(isSelected ? VintageTheme.brightBrass : iconColor)
                    .frame(width: 18)

                Text(title)
                    .font(VintageTheme.swiftUIFont(choice: .americanTypewriter, size: 13, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? VintageTheme.creamText : VintageTheme.creamText.opacity(0.85))
                    .lineLimit(1)

                Spacer()

                Text("\(count)")
                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 11))
                    .foregroundStyle(isSelected ? VintageTheme.brightBrass : VintageTheme.warmMutedText)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(isSelected ? VintageTheme.cardSelectedSurface : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(isSelected ? VintageTheme.agedBrass.opacity(0.5) : Color.clear, lineWidth: 1)
                    )
            )
            .padding(.horizontal, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Folder Create/Edit Sheet

public struct FolderEditorSheet: View {
    public enum Mode {
        case create
        case edit(NoteFolder)
    }

    @Environment(\.dismiss) private var dismiss
    let mode: Mode
    let onSave: (String, String, FolderColor) -> Void

    @LocalState private var name: String = ""
    @LocalState private var iconName: String = "folder"
    @LocalState private var colorTag: FolderColor = .brass

    public init(mode: Mode, onSave: @escaping (String, String, FolderColor) -> Void) {
        self.mode = mode
        self.onSave = onSave
        if case .edit(let folder) = mode {
            _name = LocalState(wrappedValue: folder.name)
            _iconName = LocalState(wrappedValue: folder.iconName)
            _colorTag = LocalState(wrappedValue: folder.colorTag)
        }
    }

    private var titleText: String {
        switch mode {
        case .create: return "New Filing Drawer"
        case .edit: return "Edit Filing Drawer"
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(titleText)
                .font(VintageTheme.swiftUIFont(choice: .americanTypewriter, size: 18, weight: .bold))
                .foregroundStyle(VintageTheme.creamText)

            VStack(alignment: .leading, spacing: 6) {
                Text("DRAWER LABEL")
                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 10.5, weight: .bold))
                    .foregroundStyle(VintageTheme.warmMutedText)
                TextField("e.g., Correspondence, Novel Drafts...", text: $name)
                    .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("EMBLEM")
                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 10.5, weight: .bold))
                    .foregroundStyle(VintageTheme.warmMutedText)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 8) {
                    ForEach(NoteFolder.availableIcons, id: \.self) { icon in
                        Button {
                            iconName = icon
                        } label: {
                            Image(systemName: icon)
                                .font(.system(size: 15))
                                .foregroundStyle(iconName == icon ? VintageTheme.brightBrass : VintageTheme.creamText)
                                .frame(width: 36, height: 32)
                                .background(
                                    RoundedRectangle(cornerRadius: 5)
                                        .fill(iconName == icon ? VintageTheme.cardSelectedSurface : VintageTheme.cardSurface)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 5)
                                                .stroke(iconName == icon ? VintageTheme.agedBrass : VintageTheme.hardwareBorder, lineWidth: 1)
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("TAB COLOR")
                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 10.5, weight: .bold))
                    .foregroundStyle(VintageTheme.warmMutedText)
                HStack(spacing: 10) {
                    ForEach(FolderColor.allCases) { color in
                        Button {
                            colorTag = color
                        } label: {
                            Circle()
                                .fill(color.color)
                                .frame(width: 24, height: 24)
                                .overlay(
                                    Circle()
                                        .stroke(colorTag == color ? VintageTheme.creamText : Color.clear, lineWidth: 2)
                                )
                        }
                        .buttonStyle(.plain)
                        .help(color.displayName)
                    }
                }
            }

            HStack {
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("Save Drawer") {
                    onSave(name, iconName, colorTag)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .tint(VintageTheme.agedBrass)
                .keyboardShortcut(.defaultAction)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.top, 4)
        }
        .padding(22)
        .frame(width: 340)
        .background(VintageTheme.cabinetSidebarBg.ignoresSafeArea())
    }
}

// MARK: - Simple Wrapping Flow Layout for #Tags

private struct FlowTagsLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 220
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX && x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
