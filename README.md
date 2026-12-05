# Typewriter Notes

A native macOS notes application built with SwiftUI, AppKit, and `AVFoundation` that brings the tactile feel, vintage aesthetics, and mechanical acoustics of a classic typewriter together with Apple Notes-style folders, search, formatting, and organization.

## Features

- **Authentic Typewriter Acoustics** ([TypewriterSoundEngine.swift](Sources/TypewriterNotesCore/TypewriterSoundEngine.swift))
  - Procedural modal synthesis (`ModalResonator` + `AVAudioEngine`) with zero external audio assets.
  - Distinct mechanical sounds for keystrikes (10 randomized variants), hollow spacebar, backspace pawl, tab stop, paper feed, carriage return + line-feed ratchet, and brass margin bell chime.
  - Dedicated audio channels for the margin bell and carriage return so rapid typing never cuts off decay.
  - 3 acoustic profiles: **Underwood No. 5 (Heavy)**, **Olympia SM3 (Crisp)**, and **Remington Quiet-Riter**.

- **Vintage Stationery & On-Page Paper Bail Scale** ([TypewriterPaperView.swift](Sources/TypewriterNotes/Editor/TypewriterPaperView.swift))
  - Full-bleed dark walnut and brass desk interface with textured cotton paper, subtle red margin thread, and 5 paper stocks (*Cotton Ivory*, *Aged Parchment*, *Ruled Ledger*, *Vintage Legal Pad*, *Carbon Night*).
  - On-page translucent alignment scale (`0`–`90`), gleaming chrome steel paper-bail rod, dark rubber rollers, and olive-green platen side brackets that track beneath your active typing line.
  - **Two-Color Ribbon Switch** (`Black Ink` / `Red Ink`), **Typewriter Center Scrolling**, and optional **Purist Mode** (disables Backspace).

- **Apple Notes-Style Organization & Rich Editing** ([NotesStore.swift](Sources/TypewriterNotesCore/NotesStore.swift))
  - 3-column layout: **Filing Cabinet** (*All Notes*, *Pinned*, *Recently Deleted*, custom colored drawers, and `#tag` filtering), **Index Cards** (instant search, sorting, drag-and-drop), and **Typewriter Sheet**.
  - Interactive click-to-toggle checklists (`☐` / `☑`), bulleted & numbered lists, bold/italic/underline/strikethrough, headings, date/time stamp, in-note Find (`⌘F`), passcode-locked notes, and export to `.txt`, `.md`, or Print/PDF.
  - Atomic JSON persistence stored locally at `~/Library/Application Support/TypewriterNotes/library.json`.

## Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `⌘N` | Insert fresh sheet (New Note) |
| `⌘D` | Duplicate current sheet |
| `⇧⌘R` | Toggle Red / Black typewriter ribbon ink |
| `⇧⌘L` | Toggle checklist item |
| `⇧⌘8` | Toggle bulleted list |
| `⇧⌘T` | Stamp current date & time |
| `⇧⌘G` | Ring margin bell |
| `⌥⌘M` | Mute / unmute typewriter sounds |
| `⌘B` / `⌘I` / `⌘U` | Bold / Italic / Underline |
| `⌘F` | Find in current sheet |
| `⌘,` | Open Typewriter & Desk Settings |

## Requirements

- macOS 14.0+
- Swift 6.0+ / Xcode Command Line Tools

## Building & Running

### Build & Run via Swift Package Manager
```bash
swift build
swift run TypewriterNotes
```

### Package Standalone macOS `.app` Bundle
```bash
./scripts/package_app.sh
open "dist/Typewriter Notes.app"
```

### Run Unit Tests
```bash
swift test -Xswiftc -plugin-path -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing
```
*(If using full Xcode, `swift test` runs directly without extra flags.)*

## Project Structure

```text
├── Package.swift
├── Sources/
│   ├── TypewriterNotesCore/   # Models, NotesStore, statistics, and modal sound synthesis
│   └── TypewriterNotes/       # SwiftUI views, AppKit NSTextView editor, and vintage theme
├── Tests/
│   └── TypewriterNotesTests/  # Unit tests for store, statistics, and audio synthesis
└── scripts/
    ├── generate_icon.swift    # Procedural AppIcon.icns generator
    └── package_app.sh         # Builds release binary & packages dist/Typewriter Notes.app
```

## License

Released under the [MIT License](LICENSE).
