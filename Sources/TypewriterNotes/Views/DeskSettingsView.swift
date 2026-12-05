import SwiftUI
import TypewriterNotesCore

public struct DeskSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: NotesStore
    @Binding var showingPasscodeSheet: Bool

    public init(store: NotesStore, showingPasscodeSheet: Binding<Bool>) {
        self.store = store
        self._showingPasscodeSheet = showingPasscodeSheet
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "gearshape.2.fill")
                        .foregroundStyle(VintageTheme.agedBrass)
                    Text("TYPEWRITER & DESK SETTINGS")
                        .font(VintageTheme.swiftUIFont(choice: .courier, size: 13, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(VintageTheme.creamText)
                }
                Spacer()
                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .tint(VintageTheme.agedBrass)
            }
            .padding(18)
            .background(VintageTheme.cabinetSidebarBg)
            .overlay(Rectangle().fill(VintageTheme.hardwareBorder).frame(height: 1), alignment: .bottom)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Sound Mechanics
                    settingsSection("MECHANICAL AUDIO") {
                        Toggle("Enable Typewriter Sound Effects", isOn: Binding(
                            get: { store.settings.soundEnabled },
                            set: { val in
                                store.updateSettings {
                                    $0.soundEnabled = val
                                    TypewriterSoundEngine.shared.isEnabled = val
                                }
                            }
                        ))

                        HStack {
                            Text("Strike Volume")
                            Spacer()
                            Slider(value: Binding(
                                get: { store.settings.soundVolume },
                                set: { val in
                                    store.updateSettings {
                                        $0.soundVolume = val
                                        TypewriterSoundEngine.shared.volume = val
                                    }
                                }
                            ), in: 0...1)
                            .frame(width: 200)
                            Text("\(Int(store.settings.soundVolume * 100))%")
                                .font(VintageTheme.swiftUIFont(choice: .courier, size: 11))
                                .frame(width: 38, alignment: .trailing)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Machine Acoustic Profile")
                                .font(VintageTheme.swiftUIFont(choice: .courier, size: 12, weight: .semibold))
                                .foregroundStyle(VintageTheme.warmMutedText)

                            ForEach(SoundProfile.allCases) { profile in
                                HStack {
                                    Button {
                                        store.updateSettings {
                                            $0.soundProfile = profile
                                            TypewriterSoundEngine.shared.profile = profile
                                        }
                                        TypewriterSoundEngine.shared.play(.keyStrike)
                                    } label: {
                                        HStack(spacing: 10) {
                                            Image(systemName: store.settings.soundProfile == profile ? "largecircle.fill.circle" : "circle")
                                                .foregroundStyle(VintageTheme.agedBrass)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(profile.displayName)
                                                    .font(VintageTheme.swiftUIFont(choice: .americanTypewriter, size: 13, weight: .semibold))
                                                    .foregroundStyle(VintageTheme.creamText)
                                                Text(profile.description)
                                                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 11))
                                                    .foregroundStyle(VintageTheme.warmMutedText)
                                            }
                                            Spacer()
                                        }
                                    }
                                    .buttonStyle(.plain)

                                    Button("Test Keys") {
                                        store.updateSettings {
                                            $0.soundProfile = profile
                                            TypewriterSoundEngine.shared.profile = profile
                                        }
                                        Task { @MainActor in
                                            let sequence: [(TypewriterSoundEvent, Int)] = [
                                                (.keyStrike, 90), (.keyStrike, 80), (.keyStrike, 105),
                                                (.spacebar, 95), (.keyStrike, 85), (.keyStrike, 90),
                                                (.marginBell, 70), (.carriageReturn, 0)
                                            ]
                                            for (evt, delayMs) in sequence {
                                                TypewriterSoundEngine.shared.play(evt)
                                                if delayMs > 0 {
                                                    try? await Task.sleep(for: .milliseconds(delayMs))
                                                }
                                            }
                                        }
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)

                                    Button("Test Return") {
                                        store.updateSettings {
                                            $0.soundProfile = profile
                                            TypewriterSoundEngine.shared.profile = profile
                                        }
                                        TypewriterSoundEngine.shared.play(.carriageReturn)
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                                .padding(8)
                                .background(
                                    RoundedRectangle(cornerRadius: 5)
                                        .fill(store.settings.soundProfile == profile ? VintageTheme.cardSelectedSurface : VintageTheme.cardSurface)
                                )
                            }
                        }
                    }

                    // Paper & Typography
                    settingsSection("PAPER STOCK & TYPEFACE") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Paper Sheet Stock")
                                .font(VintageTheme.swiftUIFont(choice: .courier, size: 12, weight: .semibold))
                                .foregroundStyle(VintageTheme.warmMutedText)

                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 135), spacing: 8)], spacing: 8) {
                                ForEach(PaperStyle.allCases) { style in
                                    let p = VintageTheme.paperPalette(for: style)
                                    let selected = store.settings.paperStyle == style
                                    Button {
                                        store.updateSettings { $0.paperStyle = style }
                                        TypewriterSoundEngine.shared.play(.paperFeed)
                                    } label: {
                                        HStack(spacing: 8) {
                                            RoundedRectangle(cornerRadius: 3)
                                                .fill(p.background)
                                                .frame(width: 22, height: 22)
                                                .overlay(RoundedRectangle(cornerRadius: 3).stroke(VintageTheme.agedBrass.opacity(0.6), lineWidth: 1))
                                            Text(style.displayName)
                                                .font(VintageTheme.swiftUIFont(choice: .courier, size: 11.5, weight: selected ? .bold : .regular))
                                                .foregroundStyle(VintageTheme.creamText)
                                                .lineLimit(1)
                                            Spacer()
                                        }
                                        .padding(7)
                                        .background(
                                            RoundedRectangle(cornerRadius: 5)
                                                .fill(selected ? VintageTheme.cardSelectedSurface : VintageTheme.cardSurface)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 5)
                                                        .stroke(selected ? VintageTheme.agedBrass : VintageTheme.hardwareBorder, lineWidth: 1)
                                                )
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Picker("Typeface", selection: Binding(
                            get: { store.settings.fontChoice },
                            set: { val in store.updateSettings { $0.fontChoice = val } }
                        )) {
                            ForEach(TypewriterFontChoice.allCases) { font in
                                Text(font.displayName).tag(font)
                            }
                        }

                        HStack {
                            Text("Type Size")
                            Spacer()
                            Slider(value: Binding(
                                get: { store.settings.fontSize },
                                set: { val in store.updateSettings { $0.fontSize = val } }
                            ), in: 13...24, step: 1)
                            .frame(width: 200)
                            Text("\(Int(store.settings.fontSize)) pt")
                                .font(VintageTheme.swiftUIFont(choice: .courier, size: 11))
                                .frame(width: 44, alignment: .trailing)
                        }
                    }

                    // Carriage & Writing Discipline
                    settingsSection("CARRIAGE & WRITING MECHANICS") {
                        HStack {
                            Text("Margin Bell Column")
                            Spacer()
                            Slider(value: Binding(
                                get: { Double(store.settings.marginColumn) },
                                set: { val in store.updateSettings { $0.marginColumn = Int(val) } }
                            ), in: 50...100, step: 2)
                            .frame(width: 200)
                            Text("Col \(store.settings.marginColumn)")
                                .font(VintageTheme.swiftUIFont(choice: .courier, size: 11))
                                .frame(width: 52, alignment: .trailing)
                        }

                        Toggle("Show Paper Bail & Column Scale", isOn: Binding(
                            get: { store.settings.showCarriageRuler },
                            set: { val in store.updateSettings { $0.showCarriageRuler = val } }
                        ))
                        Toggle("Show Classic Red Left Margin Line", isOn: Binding(
                            get: { store.settings.showMarginRule },
                            set: { val in store.updateSettings { $0.showMarginRule = val } }
                        ))
                        Toggle("Tactile Carriage Micro-Motion", isOn: Binding(
                            get: { store.settings.carriageAnimationEnabled },
                            set: { val in store.updateSettings { $0.carriageAnimationEnabled = val } }
                        ))
                        Toggle("Typewriter Center Scrolling (Keep Line Centered)", isOn: Binding(
                            get: { store.settings.typewriterScrolling },
                            set: { val in store.updateSettings { $0.typewriterScrolling = val } }
                        ))
                        Toggle("Spell Check Underlines", isOn: Binding(
                            get: { store.settings.spellCheckEnabled },
                            set: { val in store.updateSettings { $0.spellCheckEnabled = val } }
                        ))
                        Toggle("Purist Typewriter Mode (Disable Backspace)", isOn: Binding(
                            get: { store.settings.puristMode },
                            set: { val in store.updateSettings { $0.puristMode = val } }
                        ))
                    }

                    // Security
                    settingsSection("LOCKED SHEETS PASSCODE") {
                        HStack {
                            Text(store.hasPasscodeSet ? "Desk passcode is configured." : "No passcode set for locked sheets.")
                                .font(VintageTheme.swiftUIFont(choice: .courier, size: 12))
                                .foregroundStyle(VintageTheme.warmMutedText)
                            Spacer()
                            Button(store.hasPasscodeSet ? "Change Passcode..." : "Set Passcode...") {
                                showingPasscodeSheet = true
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
                .padding(20)
            }
        }
        .frame(width: 560, height: 620)
        .background(VintageTheme.indexDrawerBg)
        .foregroundStyle(VintageTheme.creamText)
    }

    private func settingsSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(VintageTheme.swiftUIFont(choice: .courier, size: 10.5, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(VintageTheme.agedBrass)

            VStack(alignment: .leading, spacing: 10) {
                content()
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(VintageTheme.cabinetSidebarBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(VintageTheme.hardwareBorder, lineWidth: 1)
                    )
            )
        }
    }
}

// MARK: - Passcode Setup Sheet

public struct PasscodeSetupSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: NotesStore
    let noteIDToLockAfter: UUID?

    @LocalState private var passcode = ""
    @LocalState private var confirmPasscode = ""
    @LocalState private var errorMessage: String?

    public init(store: NotesStore, noteIDToLockAfter: UUID? = nil) {
        self.store = store
        self.noteIDToLockAfter = noteIDToLockAfter
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "lock.shield.fill")
                    .foregroundStyle(VintageTheme.agedBrass)
                Text("Set Desk Lock Passcode")
                    .font(VintageTheme.swiftUIFont(choice: .americanTypewriter, size: 17, weight: .bold))
                    .foregroundStyle(VintageTheme.creamText)
            }

            Text("Protected sheets require this passcode to view or edit.")
                .font(VintageTheme.swiftUIFont(choice: .courier, size: 12))
                .foregroundStyle(VintageTheme.warmMutedText)

            SecureField("New Passcode (min 4 characters)", text: $passcode)
                .textFieldStyle(.roundedBorder)

            SecureField("Confirm Passcode", text: $confirmPasscode)
                .textFieldStyle(.roundedBorder)

            if let errorMessage {
                Text(errorMessage)
                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 11.5))
                    .foregroundStyle(VintageTheme.ribbonRedAccent)
            }

            HStack {
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("Save Passcode") {
                    save()
                }
                .buttonStyle(.borderedProminent)
                .tint(VintageTheme.agedBrass)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 340)
        .background(VintageTheme.cabinetSidebarBg)
    }

    private func save() {
        guard passcode.count >= 4 else {
            errorMessage = "Passcode must be at least 4 characters."
            return
        }
        guard passcode == confirmPasscode else {
            errorMessage = "Passcodes do not match."
            return
        }
        store.setPasscode(passcode)
        if let id = noteIDToLockAfter {
            store.lockNote(id)
        }
        dismiss()
    }
}
