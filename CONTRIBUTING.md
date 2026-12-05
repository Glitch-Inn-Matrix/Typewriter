# Contributing to Typewriter Notes

Thank you for your interest in contributing to **Typewriter Notes**!

## Ways to Contribute

- **Report bugs** using the [Bug Report](.github/ISSUE_TEMPLATE/bug_report.yml) template.
- **Suggest features** using the [Feature Request](.github/ISSUE_TEMPLATE/feature_request.yml) template.
- **Submit Pull Requests** for bug fixes, sound refinements, paper themes, or documentation improvements.

## Local Development Setup

### Requirements
- macOS 14.0 or newer
- Swift 6.0+ (Xcode 16+ or Xcode Command Line Tools)

### Clone & Build
```bash
git clone https://github.com/Glitch-Inn-Matrix/Typewriter.git
cd Typewriter
swift build
swift run TypewriterNotes
```

### Running Tests
If using full Xcode:
```bash
swift test
```
If using Xcode Command Line Tools only:
```bash
swift test -Xswiftc -plugin-path -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing
```

### Packaging the `.app` Bundle
```bash
./scripts/package_app.sh --universal --zip
```

## Pull Request Guidelines

1. Keep changes focused and modular (`TypewriterNotesCore` for pure logic/audio/storage, `TypewriterNotes` for UI).
2. Add or update unit tests in `Tests/TypewriterNotesTests/` for core logic changes.
3. Ensure `swift build` and all unit tests pass before opening a PR.
4. By submitting a contribution, you agree that your work will be licensed under the [MIT License](LICENSE).
