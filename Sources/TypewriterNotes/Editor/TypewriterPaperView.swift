import AppKit
import SwiftUI
import TypewriterNotesCore

public struct TypewriterPaperView: View {
    @Bindable var store: NotesStore
    @Bindable var controller: EditorController
    let note: TypewriterNote
    @Binding var showingSettings: Bool
    @Binding var showingPasscodeSheet: Bool

    @LocalState private var unlockInput: String = ""
    @LocalState private var unlockError: String?
    @LocalState private var bellPulsing: Bool = false
    @LocalState private var puristBannerVisible: Bool = false
    @LocalState private var editorTopYInPaper: CGFloat = 112
    @FocusState private var titleFocused: Bool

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

    private var palette: VintageTheme.PaperPalette {
        VintageTheme.paperPalette(for: store.settings.paperStyle)
    }

    private var isUnlocked: Bool {
        store.isNoteUnlocked(note)
    }

    public var body: some View {
        VStack(spacing: 0) {
            TypewriterRibbonToolbar(
                store: store,
                controller: controller,
                note: note,
                showingSettings: $showingSettings,
                showingPasscodeSheet: $showingPasscodeSheet
            )

            ZStack {
                VintageTheme.deskBackground.ignoresSafeArea()

                // Subtle desk blotter vignette
                RadialGradient(
                    colors: [
                        Color.white.opacity(0.03),
                        Color.black.opacity(0.35)
                    ],
                    center: .center,
                    startRadius: 120,
                    endRadius: 680
                )
                .ignoresSafeArea()

                if note.isLocked && !isUnlocked {
                    lockedSheetView
                } else {
                    paperStageView
                        .offset(x: controller.carriageJoltOffset)
                }

                if puristBannerVisible {
                    VStack {
                        HStack(spacing: 8) {
                            Image(systemName: "lock.shield")
                            Text("Purist Typewriter Mode: Backspace disabled — overstrike or disable in Desk Settings")
                                .font(VintageTheme.swiftUIFont(choice: .courier, size: 12, weight: .semibold))
                        }
                        .foregroundStyle(VintageTheme.creamText)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(VintageTheme.cabinetSidebarBg)
                                .overlay(Capsule().stroke(VintageTheme.agedBrass.opacity(0.6), lineWidth: 1))
                        )
                        .shadow(color: .black.opacity(0.5), radius: 8, y: 4)
                        .padding(.top, 16)
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }

            brassStatusBar
        }
        .onChange(of: controller.bellFlashCounter) { _, _ in
            withAnimation(.easeOut(duration: 0.12)) {
                bellPulsing = true
            }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(500))
                withAnimation(.easeIn(duration: 0.25)) {
                    bellPulsing = false
                }
            }
        }
        .onChange(of: controller.puristToastCounter) { _, _ in
            withAnimation(.easeOut(duration: 0.18)) {
                puristBannerVisible = true
            }
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2.2))
                withAnimation(.easeIn(duration: 0.25)) {
                    puristBannerVisible = false
                }
            }
        }
    }

    // MARK: - Paper Stage

    private var paperStageView: some View {
        GeometryReader { stageGeo in
            let paperHeight = max(240, stageGeo.size.height - 22)
            let rawBailY = editorTopYInPaper + controller.caretBottomYInScrollView + 6
            let clampedBailY = min(max(editorTopYInPaper + 28, rawBailY), paperHeight - 48)

            ZStack(alignment: .topLeading) {
                // Physical sheet background
                RoundedRectangle(cornerRadius: 3)
                    .fill(palette.background)
                    .shadow(color: palette.shadowColor, radius: 18, x: 0, y: 10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 3)
                            .stroke(Color.black.opacity(0.18), lineWidth: 1)
                    )

                // Cotton fiber grain & ruled lines
                PaperSurfaceOverlay(
                    style: store.settings.paperStyle,
                    palette: palette,
                    showMarginRule: store.settings.showMarginRule
                )
                .clipShape(RoundedRectangle(cornerRadius: 3))
                .allowsHitTesting(false)

                VStack(alignment: .leading, spacing: 0) {
                    if note.isTrashed {
                        trashedNoticeBar
                    }

                    // Sheet Header: Stamp date, folder badge, editable title
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            Text(formattedHeaderDate(note.updatedAt).uppercased())
                                .font(VintageTheme.swiftUIFont(choice: .courier, size: 11))
                                .tracking(0.8)
                                .foregroundStyle(palette.placeholderColor)

                            if let folder = store.folder(for: note) {
                                HStack(spacing: 4) {
                                    Image(systemName: folder.iconName)
                                        .font(.system(size: 10))
                                    Text(folder.name.uppercased())
                                        .font(VintageTheme.swiftUIFont(choice: .courier, size: 10, weight: .semibold))
                                        .tracking(0.6)
                                }
                                .foregroundStyle(folder.colorTag.color)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(
                                    RoundedRectangle(cornerRadius: 3)
                                        .stroke(folder.colorTag.color.opacity(0.5), lineWidth: 1)
                                )
                            }

                            Spacer()

                            if note.isPinned {
                                Label("PINNED", systemImage: "pin.fill")
                                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 10, weight: .bold))
                                    .foregroundStyle(VintageTheme.agedBrass)
                            }
                        }

                        TextField(
                            "UNTITLED SHEET...",
                            text: Binding(
                                get: { note.title },
                                set: { newTitle in
                                    store.updateNoteTitle(id: note.id, title: newTitle)
                                }
                            )
                        )
                        .textFieldStyle(.plain)
                        .font(VintageTheme.swiftUIFont(
                            choice: store.settings.fontChoice,
                            size: CGFloat(store.settings.fontSize) + 7,
                            weight: .bold
                        ))
                        .foregroundStyle(palette.titleColor)
                        .focused($titleFocused)
                        .disabled(note.isTrashed)
                        .onSubmit {
                            controller.focusEditor()
                        }

                        if !note.extractedTags.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(note.extractedTags, id: \.self) { tag in
                                        Button {
                                            store.selectedTagFilter = (store.selectedTagFilter == tag) ? nil : tag
                                        } label: {
                                            Text("#\(tag)")
                                                .font(VintageTheme.swiftUIFont(choice: .courier, size: 11, weight: .medium))
                                                .foregroundStyle(palette.placeholderColor)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 3)
                                                        .fill(palette.placeholderColor.opacity(0.1))
                                                )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        Rectangle()
                            .fill(palette.placeholderColor.opacity(0.24))
                            .frame(height: 1)
                            .padding(.top, 4)
                    }
                    .padding(.leading, 48)
                    .padding(.trailing, 42)
                    .padding(.top, 24)
                    .padding(.bottom, 6)

                    // Mechanical NSTextView Editor
                    TypewriterTextView(
                        noteID: note.id,
                        plainText: note.plainText,
                        rtfData: note.rtfData,
                        settings: store.settings,
                        isEditable: !note.isTrashed,
                        controller: controller
                    ) { id, plain, rtf in
                        store.updateNoteContent(id: id, plainText: plain, rtfData: rtf)
                    }
                    .background(
                        GeometryReader { geo in
                            Color.clear
                                .preference(
                                    key: EditorOriginYKey.self,
                                    value: geo.frame(in: .named("paperSheetSpace")).minY
                                )
                        }
                    )
                }

                // Authentic On-Page Typewriter Paper Bail Rod & Column Scale
                if store.settings.showCarriageRuler {
                    PaperBailScaleOverlay(
                        cursorColumn: controller.cursorColumn,
                        marginColumn: store.settings.marginColumn,
                        bellPulsing: bellPulsing
                    )
                    .offset(y: clampedBailY)
                    .animation(.spring(response: 0.16, dampingFraction: 0.86), value: clampedBailY)
                    .allowsHitTesting(false)
                }
            }
            .coordinateSpace(name: "paperSheetSpace")
            .onPreferenceChange(EditorOriginYKey.self) { minY in
                if minY > 0 {
                    editorTopYInPaper = minY
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 26)
            .padding(.top, 12)
            .padding(.bottom, 12)
        }
    }

    // MARK: - Trashed & Locked Overlays

    private var trashedNoticeBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "trash")
                .foregroundStyle(VintageTheme.ribbonRedAccent)
            Text("This sheet is in Recently Deleted and is read-only.")
                .font(VintageTheme.swiftUIFont(choice: .courier, size: 12, weight: .medium))
                .foregroundStyle(palette.titleColor)
            Spacer()
            Button("Restore Sheet") {
                store.restoreNote(note.id)
                TypewriterSoundEngine.shared.play(.paperFeed)
            }
            .buttonStyle(.borderedProminent)
            .tint(VintageTheme.agedBrass)
            .controlSize(.small)

            Button("Delete Forever", role: .destructive) {
                store.deleteNotePermanently(note.id)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(palette.placeholderColor.opacity(0.14))
    }

    private var lockedSheetView: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(VintageTheme.cardSurface)
                    .frame(width: 76, height: 76)
                    .overlay(Circle().stroke(VintageTheme.agedBrass, lineWidth: 2))
                Image(systemName: "lock.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(VintageTheme.agedBrass)
            }

            Text(note.displayTitle)
                .font(VintageTheme.swiftUIFont(choice: .americanTypewriter, size: 22, weight: .bold))
                .foregroundStyle(VintageTheme.creamText)

            Text("This sheet is sealed. Enter your desk passcode to unlock.")
                .font(VintageTheme.swiftUIFont(choice: .courier, size: 13))
                .foregroundStyle(VintageTheme.warmMutedText)

            HStack(spacing: 10) {
                SecureField("Passcode", text: $unlockInput)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)
                    .onSubmit { attemptUnlock() }

                Button("Unlock") {
                    attemptUnlock()
                }
                .buttonStyle(.borderedProminent)
                .tint(VintageTheme.agedBrass)
            }

            if let unlockError {
                Text(unlockError)
                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 12))
                    .foregroundStyle(VintageTheme.ribbonRedAccent)
            }
        }
        .padding(40)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(VintageTheme.cabinetSidebarBg)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(VintageTheme.agedBrass.opacity(0.4), lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.6), radius: 20)
    }

    private func attemptUnlock() {
        if store.unlockNoteForSession(note.id, passcode: unlockInput) {
            unlockInput = ""
            unlockError = nil
            TypewriterSoundEngine.shared.play(.paperFeed)
        } else {
            unlockError = "Incorrect passcode."
            TypewriterSoundEngine.shared.play(.backspace)
        }
    }

    // MARK: - Bottom Brass Status Plate

    private var brassStatusBar: some View {
        let words = isUnlocked ? NoteStatistics.wordCount(in: note.plainText) : 0
        let chars = isUnlocked ? NoteStatistics.characterCount(in: note.plainText) : 0
        let mins = NoteStatistics.estimatedReadingMinutes(wordCount: words)

        return HStack(spacing: 16) {
            HStack(spacing: 12) {
                Text("LN \(controller.cursorLine)")
                Text("•")
                Text("COL \(controller.cursorColumn)")
                Text("•")
                Text("\(words) WORDS")
                Text("•")
                Text("\(chars) CHARS")
                Text("•")
                Text("\(mins) MIN READ")
            }
            .font(VintageTheme.swiftUIFont(choice: .courier, size: 11, weight: .medium))
            .foregroundStyle(VintageTheme.warmMutedText)

            Spacer()

            if store.settings.puristMode {
                Text("PURIST MODE")
                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 10, weight: .bold))
                    .foregroundStyle(VintageTheme.ribbonRedAccent)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .overlay(
                        RoundedRectangle(cornerRadius: 3)
                            .stroke(VintageTheme.ribbonRedAccent.opacity(0.6), lineWidth: 1)
                    )
            }

            Text("BELL @ COL \(store.settings.marginColumn)")
                .font(VintageTheme.swiftUIFont(choice: .courier, size: 10.5))
                .foregroundStyle(VintageTheme.agedBrass.opacity(0.85))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 7)
        .background(VintageTheme.cabinetSidebarBg)
        .overlay(
            Rectangle()
                .fill(VintageTheme.hardwareBorder)
                .frame(height: 1),
            alignment: .top
        )
    }

    private func formattedHeaderDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateStyle = .long
        f.timeStyle = .short
        return f.string(from: date)
    }
}

// MARK: - Paper Grain & Ruled Lines Overlay

private struct PaperSurfaceOverlay: View {
    let style: PaperStyle
    let palette: VintageTheme.PaperPalette
    let showMarginRule: Bool

    var body: some View {
        Canvas { ctx, size in
            var seed: UInt64 = 0x123456789ABCDEF
            let dotCount = 1200
            for _ in 0..<dotCount {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let x = CGFloat((seed >> 16) & 0xFFFF) / 65535.0 * size.width
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let y = CGFloat((seed >> 16) & 0xFFFF) / 65535.0 * size.height
                let isDark = (seed & 1) == 0
                let color = isDark
                    ? Color.black.opacity(palette.grainOpacity)
                    : Color.white.opacity(palette.grainOpacity * 0.7)
                ctx.fill(Path(CGRect(x: x, y: y, width: 1.2, height: 1.2)), with: .color(color))
            }

            if style.hasRuledLines {
                let lineSpacing: CGFloat = 28
                var y: CGFloat = 112
                while y < size.height - 20 {
                    let lineRect = CGRect(x: 0, y: y, width: size.width, height: 1)
                    ctx.fill(Path(lineRect), with: .color(palette.ruledLineColor))
                    y += lineSpacing
                }
            }

            if showMarginRule {
                let marginRect = CGRect(x: 34, y: 0, width: 1.2, height: size.height)
                ctx.fill(Path(marginRect), with: .color(palette.marginRuleColor))
            }
        }
    }
}

private struct EditorOriginYKey: PreferenceKey {
    static let defaultValue: CGFloat = 112
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        let next = nextValue()
        if next > 0 {
            value = next
        }
    }
}

// MARK: - On-Page Typewriter Paper Bail Rod & Column Scale

private struct PaperBailScaleOverlay: View {
    let cursorColumn: Int
    let marginColumn: Int
    let bellPulsing: Bool

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let leftMargin: CGFloat = 48
            let rightMargin: CGFloat = 44
            let scaleWidth = max(160, width - leftMargin - rightMargin)
            let maxCols = 90.0

            let colFrac = min(1.0, max(0.0, Double(cursorColumn - 1) / maxCols))
            let bellFrac = min(1.0, max(0.0, Double(marginColumn - 1) / maxCols))

            ZStack(alignment: .topLeading) {
                // Left & right vintage olive-green platen side brackets extending outside paper edges
                HStack {
                    sidePlatenBracket(isLeft: true)
                    Spacer()
                    sidePlatenBracket(isLeft: false)
                }
                .padding(.horizontal, -18)
                .offset(y: -4)

                VStack(spacing: 0) {
                    // Translucent ivory alignment scale strip with engraved 0..90 ticks & numerals
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Color(red: 0.96, green: 0.935, blue: 0.875).opacity(0.84))
                            .overlay(
                                Rectangle()
                                    .fill(Color.white.opacity(0.55))
                                    .frame(height: 1),
                                alignment: .top
                            )
                            .overlay(
                                Rectangle()
                                    .fill(Color.black.opacity(0.24))
                                    .frame(height: 1),
                                alignment: .bottom
                            )

                        Canvas { ctx, size in
                            for col in 0...90 {
                                let x = leftMargin + scaleWidth * (Double(col) / maxCols)
                                let isTen = col % 10 == 0
                                let isFive = col % 5 == 0
                                let tickH: CGFloat = isTen ? 6.5 : (isFive ? 4.5 : 2.5)
                                let rect = CGRect(x: x, y: 0, width: isTen ? 1.1 : 0.75, height: tickH)
                                ctx.fill(
                                    Path(rect),
                                    with: .color(Color(red: 0.18, green: 0.15, blue: 0.12).opacity(isTen ? 0.85 : 0.55))
                                )

                                if isTen {
                                    let text = Text("\(col)")
                                        .font(.custom("Courier", size: 7.5).weight(.bold))
                                        .foregroundStyle(Color(red: 0.20, green: 0.17, blue: 0.14).opacity(0.88))
                                    ctx.draw(text, at: CGPoint(x: x, y: size.height - 4.5), anchor: .center)
                                }
                            }
                        }

                        // Margin bell indicator pin on the scale
                        Rectangle()
                            .fill(bellPulsing ? VintageTheme.brightBrass : VintageTheme.ribbonRedAccent.opacity(0.85))
                            .frame(width: 2, height: 15)
                            .offset(x: leftMargin + scaleWidth * bellFrac - 1)

                        // Live column cursor needle
                        Rectangle()
                            .fill(VintageTheme.ribbonRedAccent)
                            .frame(width: 1.5, height: 9)
                            .offset(x: leftMargin + scaleWidth * colFrac - 0.75, y: -3)
                    }
                    .frame(height: 16)
                    .shadow(color: .black.opacity(0.14), radius: 2, y: 1)

                    // Gleaming 3D Chrome Steel Paper Bail Rod + Two Rubber Bail Rollers
                    ZStack(alignment: .center) {
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.88, green: 0.88, blue: 0.87),
                                        Color(red: 0.98, green: 0.98, blue: 0.97),
                                        Color(red: 0.62, green: 0.61, blue: 0.59),
                                        Color(red: 0.26, green: 0.25, blue: 0.24),
                                        Color(red: 0.50, green: 0.49, blue: 0.47)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(height: 6)
                            .padding(.horizontal, -16)
                            .shadow(color: .black.opacity(0.35), radius: 3, y: 2.5)

                        // Two dark rubber paper bail rollers gripping the page
                        HStack {
                            Spacer()
                            rubberBailRoller
                            Spacer()
                            Spacer()
                            rubberBailRoller
                            Spacer()
                        }
                    }
                    .frame(height: 13)
                    .offset(y: -1)
                }
            }
        }
        .frame(height: 36)
    }

    private func sidePlatenBracket(isLeft: Bool) -> some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.16, green: 0.30, blue: 0.21),
                        Color(red: 0.11, green: 0.22, blue: 0.15)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: 22, height: 42)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.45), radius: 4, x: isLeft ? -1 : 1, y: 2)
    }

    private var rubberBailRoller: some View {
        RoundedRectangle(cornerRadius: 2.5)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.22, green: 0.20, blue: 0.19),
                        Color(red: 0.08, green: 0.075, blue: 0.07),
                        Color(red: 0.17, green: 0.16, blue: 0.15)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: 28, height: 13)
            .overlay(
                RoundedRectangle(cornerRadius: 2.5)
                    .stroke(Color.black.opacity(0.5), lineWidth: 0.8)
            )
            .shadow(color: .black.opacity(0.38), radius: 2, y: 2)
    }
}
