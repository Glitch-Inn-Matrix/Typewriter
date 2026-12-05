import AppKit
import SwiftUI
import TypewriterNotesCore

public struct ContentView: View {
    @Bindable var store: NotesStore
    @Bindable var controller: EditorController
    @Binding var showingSettings: Bool
    @LocalState private var showingPasscodeSheet = false
    @LocalState private var columnVisibility: NavigationSplitViewVisibility = .all

    public init(
        store: NotesStore,
        controller: EditorController,
        showingSettings: Binding<Bool>
    ) {
        self.store = store
        self.controller = controller
        self._showingSettings = showingSettings
    }

    public var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            FoldersSidebarView(store: store)
                .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 280)
        } content: {
            NotesListView(store: store, showingPasscodeSheet: $showingPasscodeSheet)
                .navigationSplitViewColumnWidth(min: 250, ideal: 295, max: 370)
        } detail: {
            if let note = store.selectedNote {
                TypewriterPaperView(
                    store: store,
                    controller: controller,
                    note: note,
                    showingSettings: $showingSettings,
                    showingPasscodeSheet: $showingPasscodeSheet
                )
            } else {
                emptyDeskPlaceholder
            }
        }
        .navigationSplitViewStyle(.balanced)
        .ignoresSafeArea(.container, edges: .top)
        .background(WindowFullBleedConfigurator())
        .preferredColorScheme(.dark)
        .tint(VintageTheme.agedBrass)
        .sheet(isPresented: $showingSettings) {
            DeskSettingsView(store: store, showingPasscodeSheet: $showingPasscodeSheet)
        }
        .sheet(isPresented: $showingPasscodeSheet) {
            PasscodeSetupSheet(
                store: store,
                noteIDToLockAfter: store.hasPasscodeSet ? nil : store.selectedNoteID
            )
        }
    }

    private var emptyDeskPlaceholder: some View {
        ZStack {
            VintageTheme.deskBackground.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "doc.plaintext")
                    .font(.system(size: 46))
                    .foregroundStyle(VintageTheme.agedBrass.opacity(0.65))
                Text("THE PLATEN IS EMPTY")
                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 14, weight: .bold))
                    .tracking(2.0)
                    .foregroundStyle(VintageTheme.creamText)
                Text("Select a sheet from the drawer or insert a fresh piece of paper.")
                    .font(VintageTheme.swiftUIFont(choice: .courier, size: 12.5))
                    .foregroundStyle(VintageTheme.warmMutedText)
                Button {
                    store.createNote()
                    TypewriterSoundEngine.shared.play(.paperFeed)
                } label: {
                    Label("Insert Fresh Sheet", systemImage: "plus")
                        .font(VintageTheme.swiftUIFont(choice: .americanTypewriter, size: 13, weight: .bold))
                }
                .buttonStyle(.borderedProminent)
                .tint(VintageTheme.agedBrass)
                .padding(.top, 4)
            }
            .padding(32)
        }
    }
}

private struct WindowFullBleedConfigurator: NSViewRepresentable {
    final class Coordinator {
        var didSetInitialFrame = false
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            configure(window, coordinator: context.coordinator)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            guard let window = nsView.window else { return }
            configure(window, coordinator: context.coordinator)
        }
    }

    @MainActor
    private func configure(_ window: NSWindow, coordinator: Coordinator) {
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.styleMask.insert(.fullSizeContentView)
        window.isMovableByWindowBackground = true
        window.backgroundColor = NSColor(calibratedRed: 0.105, green: 0.090, blue: 0.078, alpha: 1.0)

        if !coordinator.didSetInitialFrame,
           let screenFrame = (window.screen ?? NSScreen.main)?.visibleFrame {
            coordinator.didSetInitialFrame = true
            window.setFrame(screenFrame, display: true)
        }
    }
}
