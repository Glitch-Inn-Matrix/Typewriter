import AppKit
import SwiftUI
import TypewriterNotesCore

@main
struct TypewriterNotesApp: App {
    @LocalState private var store = NotesStore()
    @LocalState private var controller = EditorController()
    @LocalState private var showingSettings = false

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("Typewriter Notes") {
            ContentView(
                store: store,
                controller: controller,
                showingSettings: $showingSettings
            )
            .frame(minWidth: 960, minHeight: 620)
            .onAppear {
                syncAudioEngine()
                NSApplication.shared.activate(ignoringOtherApps: true)
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                store.saveNow()
            }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1440, height: 900)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Sheet") {
                    store.createNote()
                    TypewriterSoundEngine.shared.play(.paperFeed)
                }
                .keyboardShortcut("n", modifiers: [.command])

                Button("Duplicate Current Sheet") {
                    if let id = store.selectedNoteID {
                        store.duplicateNote(id)
                        TypewriterSoundEngine.shared.play(.paperFeed)
                    }
                }
                .keyboardShortcut("d", modifiers: [.command])
                .disabled(store.selectedNoteID == nil)
            }

            CommandGroup(replacing: .appSettings) {
                Button("Typewriter & Desk Settings...") {
                    showingSettings = true
                }
                .keyboardShortcut(",", modifiers: [.command])
            }

            CommandMenu("Typewriter") {
                Button("Toggle Red / Black Ribbon") {
                    controller.toggleRibbon()
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])

                Button("Toggle Checklist Item") {
                    controller.toggleChecklist()
                }
                .keyboardShortcut("l", modifiers: [.command, .shift])

                Button("Toggle Bullet List") {
                    controller.toggleBulletList()
                }
                .keyboardShortcut("8", modifiers: [.command, .shift])

                Button("Stamp Date & Time") {
                    controller.insertDateStamp()
                }
                .keyboardShortcut("t", modifiers: [.command, .shift])

                Divider()

                Button("Bold") {
                    controller.toggleBold()
                }
                .keyboardShortcut("b", modifiers: [.command])

                Button("Italic") {
                    controller.toggleItalic()
                }
                .keyboardShortcut("i", modifiers: [.command])

                Button("Underline") {
                    controller.toggleUnderline()
                }
                .keyboardShortcut("u", modifiers: [.command])

                Divider()

                Button(store.settings.soundEnabled ? "Mute Typewriter Sounds" : "Unmute Typewriter Sounds") {
                    store.updateSettings {
                        $0.soundEnabled.toggle()
                        TypewriterSoundEngine.shared.isEnabled = $0.soundEnabled
                    }
                }
                .keyboardShortcut("m", modifiers: [.command, .option])

                Button("Ring Margin Bell") {
                    TypewriterSoundEngine.shared.play(.marginBell)
                    controller.bellFlashCounter += 1
                }
                .keyboardShortcut("g", modifiers: [.command, .shift])
            }
        }
    }

    private func syncAudioEngine() {
        let engine = TypewriterSoundEngine.shared
        engine.isEnabled = store.settings.soundEnabled
        engine.volume = store.settings.soundVolume
        engine.profile = store.settings.soundProfile
    }
}
