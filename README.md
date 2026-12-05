# Typewriter Notes

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-black?logo=apple)](https://github.com/Glitch-Inn-Matrix/Typewriter/releases/latest)
[![Swift 6](https://img.shields.io/badge/Swift-6.0-orange?logo=swift)](Package.swift)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![CI](https://github.com/Glitch-Inn-Matrix/Typewriter/actions/workflows/ci.yml/badge.svg)](https://github.com/Glitch-Inn-Matrix/Typewriter/actions/workflows/ci.yml)

A native macOS notes application built with SwiftUI, AppKit, and `AVFoundation` that brings the tactile feel, vintage aesthetics, and mechanical acoustics of a classic typewriter together with Apple Notes-style folders, search, formatting, and organization.

---

## Download & Install (macOS)

### Option 1: One-Line Terminal Install (Recommended)
Downloads the latest release from GitHub, verifies its SHA-256 checksum, installs into `/Applications`, and opens the app directly:

```bash
curl -fsSL https://raw.githubusercontent.com/Glitch-Inn-Matrix/Typewriter/main/scripts/install.sh | bash
```

### Option 2: Manual ZIP Download
1. Download **`Typewriter-Notes-macOS.zip`** from the [Latest Release](https://github.com/Glitch-Inn-Matrix/Typewriter/releases/latest) (Universal Binary — runs natively on both **Apple Silicon** and **Intel** Macs running macOS 14.0+).
2. Double-click the `.zip` to extract **`Typewriter Notes.app`** and move it into **Applications**.
3. **First launch on macOS (Gatekeeper notice):** Because this open-source app is ad-hoc signed without a paid Apple Developer ID certificate, macOS may show *"Apple could not verify Typewriter Notes"*:
   - Click **Done** (do **not** click *Move to Bin*).
   - Open **System Settings → Privacy & Security**, scroll down to the Security section, and click **Open Anyway** next to *"Typewriter Notes was blocked"*.
   - Or clear the browser quarantine attribute once in Terminal:
     ```bash
     xattr -cr "/Applications/Typewriter Notes.app"
     ```

---

## Features

- **Authentic Typewriter Acoustics** ([TypewriterSoundEngine.swift](Sources/TypewriterNotesCore/TypewriterSoundEngine.swift))
  - Procedural modal synthesis (`ModalResonator` + `AVAudioEngine`) with zero external audio assets.
  - Distinct mechanical sounds for keystrikes (10 randomized variants), hollow spacebar, backspace pawl, tab stop, paper feed, carriage return + line-feed ratchet, and brass margin bell chime.
  - Dedicated audio channels for the margin bell and carriage return so rapid typing never cuts off decay.
  - 3 acoustic profiles: **Underwood No. 5 (Heavy)**, **Olympia SM3 (Crisp)**, and **Remington Quiet-Riter**.

- **Vintage Stationery & On-Page Paper Bail Scale** ([TypewriterPaperView.swift](Sources/TypewriterNotes/Editor/TypewriterPaperView.swift))
  - Full-bleed dark walnut and brass desk interface with textured cotton paper, subtle red margin thread, and 5 paper stocks (*Cotton Ivory*, *Aged Parchment*, *Ruled Ledger*, *Vintage Legal Pad*, *Carbon Night*).
  - On-page translucent alignment scale (`0`–`90`), chrome steel paper-bail rod, dark rubber rollers, and olive-green platen side brackets that track beneath your active typing line.
  - **Two-Color Ribbon Switch** (`Black Ink` / `Red Ink`), **Typewriter Center Scrolling**, and optional **Purist Mode** (disables Backspace).

- **Apple Notes-Style Organization & Rich Editing** ([NotesStore.swift](Sources/TypewriterNotesCore/NotesStore.swift))
  - 3-column layout: **Filing Cabinet** (*All Notes*, *Pinned*, *Recently Deleted*, custom colored drawers, and `#tag` filtering), **Index Cards** (instant search, sorting, drag-and-drop), and **Typewriter Sheet**.
  - Interactive click-to-toggle checklists (`☐` / `☑`), bulleted & numbered lists, bold/italic/underline/strikethrough, headings, date/time stamp, in-note Find (`⌘F`), passcode-locked notes, and export to `.txt`, `.md`, or Print/PDF.
  - Atomic JSON persistence stored locally at `~/Library/Application Support/TypewriterNotes/library.json`.

---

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

---

## Build from Source

### Requirements
- macOS 14.0+
- Swift 6.0+ (Xcode 16+ or Xcode Command Line Tools)

### Run Directly
```bash
git clone https://github.com/Glitch-Inn-Matrix/Typewriter.git
cd Typewriter
swift build
swift run TypewriterNotes
```

### Package Universal `.app` & `.zip`
```bash
./scripts/package_app.sh --universal --zip
open "dist/Typewriter Notes.app"
```

### Run Unit Tests
```bash
swift test
# Or under Command Line Tools only:
swift test -Xswiftc -plugin-path -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing
```

---

## Project Structure

```text
├── .github/
│   ├── ISSUE_TEMPLATE/
│   ├── PULL_REQUEST_TEMPLATE.md
│   └── workflows/             # CI tests & automated macOS release packaging
├── Package.swift
├── Sources/
│   ├── TypewriterNotesCore/   # Models, NotesStore, statistics, and modal sound synthesis
│   └── TypewriterNotes/       # SwiftUI views, AppKit NSTextView editor, and vintage theme
├── Tests/
│   └── TypewriterNotesTests/  # Unit tests for store, statistics, and audio synthesis
├── scripts/
│   ├── generate_icon.swift    # Procedural AppIcon.icns generator
│   └── package_app.sh         # Builds release binary & packages Typewriter Notes.app
├── CODE_OF_CONDUCT.md
├── CONTRIBUTING.md
├── LICENSE
└── SECURITY.md
```

---

## Contributing & Community

Contributions are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) and our [Code of Conduct](CODE_OF_CONDUCT.md) before opening an issue or pull request. For security disclosures, see [SECURITY.md](SECURITY.md).

## License & Copyright

Copyright © 2026 **Akhalaq Monis**. Released under the [MIT License](LICENSE).
