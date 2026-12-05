import AppKit
import SwiftUI
import TypewriterNotesCore
import UniformTypeIdentifiers

public struct TypewriterRibbonToolbar: View {
    @Bindable var store: NotesStore
    @Bindable var controller: EditorController
    let note: TypewriterNote
    @Binding var showingSettings: Bool
    @Binding var showingPasscodeSheet: Bool

    public init(
        store: NotesStore,
        controller: EditorController,
        note: TypewriterNote,
        showingSettings: Binding<Bool>,
        showingPasscodeSheet: Binding<Bool>
    ) {
        self.store = store
        self.controller = controller
        self.note = note
        self._showingSettings = showingSettings
        self._showingPasscodeSheet = showingPasscodeSheet
    }

    private var canEdit: Bool {
        !note.isTrashed && store.isNoteUnlocked(note)
    }

    public var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                // Two-Color Typewriter Ribbon Switch
                Button {
                    controller.toggleRibbon()
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(controller.currentRibbon == .redInk ? VintageTheme.ribbonRedAccent : Color(red: 0.14, green: 0.13, blue: 0.12))
                            .frame(width: 10, height: 10)
                            .overlay(Circle().stroke(VintageTheme.agedBrass, lineWidth: 1))
                        Text(controller.currentRibbon == .redInk ? "RED INK" : "BLACK INK")
                            .font(VintageTheme.swiftUIFont(choice: .courier, size: 10.5, weight: .bold))
                    }
                    .foregroundStyle(VintageTheme.creamText)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(VintageTheme.cardSurface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(controller.currentRibbon == .redInk ? VintageTheme.ribbonRedAccent.opacity(0.8) : VintageTheme.hardwareBorder, lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(.plain)
                .disabled(!canEdit)
                .help("Toggle Red / Black Ribbon Ink (⇧⌘R)")

                toolbarDivider

                // Text Formatting Keys
                Group {
                    ribbonKeyButton("B", active: controller.isBoldActive, help: "Bold (⌘B)") {
                        controller.toggleBold()
                    }
                    ribbonKeyButton("I", italic: true, active: controller.isItalicActive, help: "Italic (⌘I)") {
                        controller.toggleItalic()
                    }
                    ribbonKeyButton("U", underline: true, active: controller.isUnderlineActive, help: "Underline (⌘U)") {
                        controller.toggleUnderline()
                    }
                    ribbonKeyButton("S", strike: true, active: controller.isStrikethroughActive, help: "Strikethrough") {
                        controller.toggleStrikethrough()
                    }
                    ribbonIconButton("textformat.size", help: "Heading Style") {
                        controller.toggleHeading()
                    }
                }
                .disabled(!canEdit)

                toolbarDivider

                // Lists, Checklists & Typewriter Stamps
                Group {
                    ribbonIconButton("checklist", help: "Checklist (⇧⌘L)") {
                        controller.toggleChecklist()
                    }
                    ribbonIconButton("list.bullet", help: "Bulleted List") {
                        controller.toggleBulletList()
                    }
                    ribbonIconButton("list.number", help: "Numbered List") {
                        controller.toggleNumberedList()
                    }
                    ribbonIconButton("calendar.badge.clock", help: "Stamp Current Date & Time") {
                        controller.insertDateStamp()
                    }
                    ribbonIconButton("minus", help: "Insert Ruled Divider") {
                        controller.insertDivider()
                    }
                    ribbonIconButton("magnifyingglass", help: "Find in Sheet (⌘F)") {
                        controller.showFindBar()
                    }
                }
                .disabled(!canEdit)

                toolbarDivider

                // Note Actions (Pin, Folder, Lock, Export)
                ribbonIconButton(note.isPinned ? "pin.fill" : "pin", active: note.isPinned, help: note.isPinned ? "Unpin Sheet" : "Pin Sheet") {
                    store.togglePin(note.id)
                }
                .disabled(note.isTrashed)

                Menu {
                    Button {
                        store.moveNote(note.id, toFolder: nil)
                    } label: {
                        Label("All Notes (No Folder)", systemImage: "tray")
                    }
                    Divider()
                    ForEach(store.folders) { folder in
                        Button {
                            store.moveNote(note.id, toFolder: folder.id)
                        } label: {
                            Label(folder.name, systemImage: folder.iconName)
                        }
                    }
                } label: {
                    toolbarLabel(systemImage: "folder", active: false)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .help("Move Sheet to Drawer")

                ribbonIconButton(note.isLocked ? "lock.fill" : "lock.open", active: note.isLocked, help: note.isLocked ? "Sheet Lock Options" : "Lock Sheet") {
                    if note.isLocked {
                        if store.isNoteUnlocked(note) {
                            store.removeLockFromNote(note.id)
                        } else {
                            TypewriterSoundEngine.shared.play(.backspace)
                        }
                    } else if store.hasPasscodeSet {
                        store.lockNote(note.id)
                    } else {
                        showingPasscodeSheet = true
                    }
                }

                Menu {
                    Button("Export as Plain Text (.txt)...") {
                        exportNote(asMarkdown: false)
                    }
                    Button("Export as Markdown (.md)...") {
                        exportNote(asMarkdown: true)
                    }
                    Divider()
                    Button("Print / Save as PDF...") {
                        printCurrentSheet()
                    }
                } label: {
                    toolbarLabel(systemImage: "square.and.arrow.up", active: false)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .help("Export or Print Sheet")

                toolbarDivider

                // Mechanical Sound & Desk Controls
                ribbonIconButton(
                    store.settings.soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill",
                    active: store.settings.soundEnabled,
                    help: store.settings.soundEnabled ? "Mute Typewriter Sounds" : "Enable Typewriter Sounds"
                ) {
                    store.updateSettings {
                        $0.soundEnabled.toggle()
                        TypewriterSoundEngine.shared.isEnabled = $0.soundEnabled
                    }
                    if store.settings.soundEnabled {
                        TypewriterSoundEngine.shared.play(.keyStrike)
                    }
                }

                ribbonIconButton("bell.fill", help: "Ring Margin Bell") {
                    TypewriterSoundEngine.shared.play(.marginBell)
                    controller.bellFlashCounter += 1
                }

                ribbonIconButton(
                    "ruler",
                    active: store.settings.showCarriageRuler,
                    help: store.settings.showCarriageRuler ? "Hide Paper Bail & Scale" : "Show Paper Bail & Scale"
                ) {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        store.updateSettings { $0.showCarriageRuler.toggle() }
                    }
                    TypewriterSoundEngine.shared.play(.tabStop)
                }

                ribbonIconButton("slider.horizontal.3", active: showingSettings, help: "Typewriter & Paper Settings") {
                    showingSettings.toggle()
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
        .background(VintageTheme.cabinetSidebarBg)
        .overlay(
            Rectangle()
                .fill(VintageTheme.hardwareBorder)
                .frame(height: 1),
            alignment: .bottom
        )
    }

    private var toolbarDivider: some View {
        Rectangle()
            .fill(VintageTheme.hardwareBorder)
            .frame(width: 1, height: 18)
            .padding(.horizontal, 2)
    }

    private func ribbonKeyButton(
        _ letter: String,
        italic: Bool = false,
        underline: Bool = false,
        strike: Bool = false,
        active: Bool = false,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(letter)
                .font(.custom("Courier New", size: 13).weight(.bold))
                .italic(italic)
                .underline(underline)
                .strikethrough(strike)
                .foregroundStyle(active ? VintageTheme.brightBrass : VintageTheme.creamText)
                .frame(width: 26, height: 24)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(active ? VintageTheme.cardSelectedSurface : VintageTheme.cardSurface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(active ? VintageTheme.agedBrass : VintageTheme.hardwareBorder, lineWidth: 1)
                        )
                )
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private func ribbonIconButton(
        _ systemImage: String,
        active: Bool = false,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            toolbarLabel(systemImage: systemImage, active: active)
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private func toolbarLabel(systemImage: String, active: Bool) -> some View {
        Image(systemName: systemImage)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(active ? VintageTheme.brightBrass : VintageTheme.creamText)
            .frame(width: 26, height: 24)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(active ? VintageTheme.cardSelectedSurface : VintageTheme.cardSurface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(active ? VintageTheme.agedBrass : VintageTheme.hardwareBorder, lineWidth: 1)
                    )
            )
    }

    // MARK: - Export & Print

    private func exportNote(asMarkdown: Bool) {
        let panel = NSSavePanel()
        let ext = asMarkdown ? "md" : "txt"
        panel.allowedContentTypes = [asMarkdown ? (UTType(filenameExtension: "md") ?? .plainText) : .plainText]
        let safeName = note.displayTitle
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        panel.nameFieldStringValue = "\(safeName).\(ext)"

        if panel.runModal() == .OK, let url = panel.url {
            let content = asMarkdown ? store.markdownExport(for: note) : "\(note.displayTitle)\n\n\(note.plainText)"
            try? content.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    private func printCurrentSheet() {
        guard let textView = controller.textView else { return }
        let printInfo = NSPrintInfo.shared
        printInfo.topMargin = 54
        printInfo.bottomMargin = 54
        printInfo.leftMargin = 60
        printInfo.rightMargin = 60
        let op = NSPrintOperation(view: textView, printInfo: printInfo)
        op.showsPrintPanel = true
        op.run()
    }
}
