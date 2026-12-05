import AppKit
import SwiftUI
import TypewriterNotesCore

@MainActor
public final class MechanicalNSTextView: NSTextView {
    public var currentPaperStyle: PaperStyle = .cottonIvory
    public var currentFontChoice: TypewriterFontChoice = .americanTypewriter
    public var currentFontSize: CGFloat = 16
    public var marginColumn: Int = 72
    public var puristMode: Bool = false
    public var typewriterScrolling: Bool = false
    public var currentRibbon: RibbonColor = .blackInk

    public var onContentDidChange: ((String, Data?) -> Void)?
    public var onCursorDidMove: ((CursorPosition, CGFloat) -> Void)?
    public var onFormattingStateDidChange: ((Bool, Bool, Bool, Bool, RibbonColor) -> Void)?
    public var onMarginBell: (() -> Void)?
    public var onCarriageReturn: (() -> Void)?
    public var onKeyStrikePulse: (() -> Void)?
    public var onPuristBlocked: (() -> Void)?

    public override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        // Let command shortcuts behave normally without mechanical keystrike sound
        if flags.contains(.command) || flags.contains(.control) {
            super.keyDown(with: event)
            return
        }

        let keyCode = event.keyCode
        let nonTypingKeys: Set<UInt16> = [
            53, // Escape
            123, 124, 125, 126, // Arrow keys
            115, 119, 116, 121, // Home, End, PageUp, PageDown
            122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111 // F-keys
        ]
        if nonTypingKeys.contains(keyCode) {
            super.keyDown(with: event)
            return
        }

        // Backspace (51) / Forward Delete (117)
        if keyCode == 51 || keyCode == 117 {
            if puristMode {
                TypewriterSoundEngine.shared.play(.backspace)
                onPuristBlocked?()
                return
            }
            TypewriterSoundEngine.shared.play(.backspace)
            super.keyDown(with: event)
            return
        }

        // Return / Enter (36 / 76)
        if keyCode == 36 || keyCode == 76 {
            TypewriterSoundEngine.shared.play(.carriageReturn)
            onCarriageReturn?()
            if handleListContinuationOnReturn() {
                return
            }
            super.keyDown(with: event)
            return
        }

        // Tab (48)
        if keyCode == 48 {
            TypewriterSoundEngine.shared.play(.tabStop)
            insertPlainString("    ")
            return
        }

        // Space (49)
        if keyCode == 49 {
            let beforePos = NoteStatistics.cursorPosition(in: string, utf16Offset: selectedRange().location)
            TypewriterSoundEngine.shared.play(.spacebar)
            onKeyStrikePulse?()
            super.keyDown(with: event)
            checkMarginBell(previousColumn: beforePos.column)
            return
        }

        // Standard printable character strike
        if let chars = event.characters, !chars.isEmpty {
            let beforePos = NoteStatistics.cursorPosition(in: string, utf16Offset: selectedRange().location)
            TypewriterSoundEngine.shared.play(.keyStrike)
            onKeyStrikePulse?()
            super.keyDown(with: event)
            checkMarginBell(previousColumn: beforePos.column)
            return
        }

        super.keyDown(with: event)
    }

    public override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let charIndex = characterIndexForInsertion(at: point)
        let nsText = string as NSString

        // Check clicked char or preceding char for interactive checklist boxes
        let candidates = [charIndex, charIndex - 1].filter { $0 >= 0 && $0 < nsText.length }
        for idx in candidates {
            let ch = nsText.substring(with: NSRange(location: idx, length: 1))
            if ch == "☐" || ch == "☑" {
                let replacement = (ch == "☐") ? "☑" : "☐"
                let range = NSRange(location: idx, length: 1)
                if shouldChangeText(in: range, replacementString: replacement) {
                    textStorage?.replaceCharacters(in: range, with: replacement)
                    didChangeText()
                    TypewriterSoundEngine.shared.play(.spacebar)
                    emitContentChange()
                }
                return
            }
        }
        super.mouseDown(with: event)
    }

    private func checkMarginBell(previousColumn: Int) {
        let afterPos = NoteStatistics.cursorPosition(in: string, utf16Offset: selectedRange().location)
        if previousColumn < marginColumn && afterPos.column >= marginColumn {
            TypewriterSoundEngine.shared.play(.marginBell)
            onMarginBell?()
        }
    }

    private func handleListContinuationOnReturn() -> Bool {
        let sel = selectedRange()
        guard sel.length == 0 else { return false }
        let nsText = string as NSString
        let lineRange = nsText.lineRange(for: NSRange(location: sel.location, length: 0))
        let lineText = nsText.substring(with: lineRange)
        let trimmedLine = lineText.replacingOccurrences(of: "\n", with: "")

        let prefixes = ["☐ ", "☑ ", "• "]
        for prefix in prefixes {
            if trimmedLine.hasPrefix(prefix) {
                let contentAfterPrefix = String(trimmedLine.dropFirst(prefix.count))
                if contentAfterPrefix.trimmingCharacters(in: .whitespaces).isEmpty {
                    // Empty item: remove prefix instead of continuing
                    let replaceRange = NSRange(location: lineRange.location, length: min(prefix.utf16.count, lineRange.length))
                    if shouldChangeText(in: replaceRange, replacementString: "") {
                        textStorage?.replaceCharacters(in: replaceRange, with: "")
                        didChangeText()
                        emitContentChange()
                    }
                    return true
                } else {
                    let nextPrefix = (prefix == "☑ ") ? "☐ " : prefix
                    insertPlainString("\n" + nextPrefix)
                    return true
                }
            }
        }

        // Numbered list continuation (e.g. "1. item")
        if let match = trimmedLine.range(of: #"^(\d+)\.\s"#, options: .regularExpression) {
            let prefixStr = String(trimmedLine[match])
            let numStr = prefixStr.split(separator: ".").first.map(String.init) ?? "1"
            let num = Int(numStr) ?? 1
            let contentAfter = String(trimmedLine[match.upperBound...])
            if contentAfter.trimmingCharacters(in: .whitespaces).isEmpty {
                let replaceRange = NSRange(location: lineRange.location, length: min(prefixStr.utf16.count, lineRange.length))
                if shouldChangeText(in: replaceRange, replacementString: "") {
                    textStorage?.replaceCharacters(in: replaceRange, with: "")
                    didChangeText()
                    emitContentChange()
                }
                return true
            } else {
                insertPlainString("\n\(num + 1). ")
                return true
            }
        }

        return false
    }

    // MARK: - Formatting & Ribbon Controls

    public func applyRibbonColor(_ ribbon: RibbonColor) {
        currentRibbon = ribbon
        let palette = VintageTheme.paperPalette(for: currentPaperStyle)
        let color = (ribbon == .redInk) ? palette.inkRed : palette.inkBlack

        var attrs = typingAttributes
        attrs[.foregroundColor] = color
        typingAttributes = attrs

        let range = selectedRange()
        if range.length > 0, let storage = textStorage, shouldChangeText(in: range, replacementString: nil) {
            storage.addAttribute(.foregroundColor, value: color, range: range)
            didChangeText()
            emitContentChange()
        }
        emitFormattingState()
    }

    public func toggleFontTrait(_ trait: NSFontTraitMask) {
        let range = selectedRange()
        if range.length > 0, let storage = textStorage, shouldChangeText(in: range, replacementString: nil) {
            let sampleFont = (storage.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont)
                ?? VintageTheme.nsFont(choice: currentFontChoice, size: currentFontSize)
            let hasTrait = NSFontManager.shared.traits(of: sampleFont).contains(trait)
            storage.enumerateAttribute(.font, in: range) { value, subRange, _ in
                let font = (value as? NSFont) ?? VintageTheme.nsFont(choice: currentFontChoice, size: currentFontSize)
                let updated: NSFont
                if hasTrait {
                    updated = NSFontManager.shared.convert(font, toNotHaveTrait: trait)
                } else {
                    updated = NSFontManager.shared.convert(font, toHaveTrait: trait)
                }
                storage.addAttribute(.font, value: updated, range: subRange)
            }
            didChangeText()
            emitContentChange()
        } else {
            var attrs = typingAttributes
            let font = (attrs[.font] as? NSFont) ?? VintageTheme.nsFont(choice: currentFontChoice, size: currentFontSize)
            let hasTrait = NSFontManager.shared.traits(of: font).contains(trait)
            attrs[.font] = hasTrait
                ? NSFontManager.shared.convert(font, toNotHaveTrait: trait)
                : NSFontManager.shared.convert(font, toHaveTrait: trait)
            typingAttributes = attrs
        }
        emitFormattingState()
    }

    public func toggleUnderline() {
        let range = selectedRange()
        if range.length > 0, let storage = textStorage, shouldChangeText(in: range, replacementString: nil) {
            let current = (storage.attribute(.underlineStyle, at: range.location, effectiveRange: nil) as? Int) ?? 0
            let next = (current == 0) ? NSUnderlineStyle.single.rawValue : 0
            storage.addAttribute(.underlineStyle, value: next, range: range)
            didChangeText()
            emitContentChange()
        } else {
            var attrs = typingAttributes
            let current = (attrs[.underlineStyle] as? Int) ?? 0
            attrs[.underlineStyle] = (current == 0) ? NSUnderlineStyle.single.rawValue : 0
            typingAttributes = attrs
        }
        emitFormattingState()
    }

    public func toggleStrikethrough() {
        let range = selectedRange()
        if range.length > 0, let storage = textStorage, shouldChangeText(in: range, replacementString: nil) {
            let current = (storage.attribute(.strikethroughStyle, at: range.location, effectiveRange: nil) as? Int) ?? 0
            let next = (current == 0) ? NSUnderlineStyle.single.rawValue : 0
            storage.addAttribute(.strikethroughStyle, value: next, range: range)
            didChangeText()
            emitContentChange()
        } else {
            var attrs = typingAttributes
            let current = (attrs[.strikethroughStyle] as? Int) ?? 0
            attrs[.strikethroughStyle] = (current == 0) ? NSUnderlineStyle.single.rawValue : 0
            typingAttributes = attrs
        }
        emitFormattingState()
    }

    public func toggleHeadingOnCurrentLine() {
        let nsText = string as NSString
        let sel = selectedRange()
        let lineRange = nsText.lineRange(for: sel)
        guard lineRange.length > 0, let storage = textStorage else {
            // Empty sheet or end line: toggle typing attribute size
            var attrs = typingAttributes
            let curFont = (attrs[.font] as? NSFont) ?? VintageTheme.nsFont(choice: currentFontChoice, size: currentFontSize)
            let isHeading = curFont.pointSize > currentFontSize + 2
            attrs[.font] = VintageTheme.nsFont(
                choice: currentFontChoice,
                size: isHeading ? currentFontSize : currentFontSize + 5,
                bold: !isHeading
            )
            typingAttributes = attrs
            return
        }

        let curFont = (storage.attribute(.font, at: lineRange.location, effectiveRange: nil) as? NSFont)
            ?? VintageTheme.nsFont(choice: currentFontChoice, size: currentFontSize)
        let isHeading = curFont.pointSize > currentFontSize + 2
        let targetFont = VintageTheme.nsFont(
            choice: currentFontChoice,
            size: isHeading ? currentFontSize : currentFontSize + 5,
            bold: !isHeading
        )
        if shouldChangeText(in: lineRange, replacementString: nil) {
            storage.addAttribute(.font, value: targetFont, range: lineRange)
            didChangeText()
            emitContentChange()
        }
    }

    public func toggleLinePrefix(_ prefix: String, alternatePrefix: String? = nil) {
        let nsText = string as NSString
        let sel = selectedRange()
        let linesRange = nsText.lineRange(for: sel)
        let segment = nsText.substring(with: linesRange)
        let lines = segment.components(separatedBy: "\n")

        var newLines: [String] = []
        for (index, line) in lines.enumerated() {
            // Preserve trailing empty split element if segment ended with newline
            if index == lines.count - 1 && line.isEmpty && segment.hasSuffix("\n") {
                newLines.append("")
                continue
            }
            if line.hasPrefix(prefix) {
                newLines.append(String(line.dropFirst(prefix.count)))
            } else if let alt = alternatePrefix, line.hasPrefix(alt) {
                newLines.append(String(line.dropFirst(alt.count)))
            } else {
                newLines.append(prefix + line)
            }
        }

        let replacement = newLines.joined(separator: "\n")
        if shouldChangeText(in: linesRange, replacementString: replacement) {
            textStorage?.replaceCharacters(in: linesRange, with: replacement)
            didChangeText()
            emitContentChange()
            TypewriterSoundEngine.shared.play(.keyStrike)
        }
    }

    public func toggleNumberedList() {
        let nsText = string as NSString
        let sel = selectedRange()
        let linesRange = nsText.lineRange(for: sel)
        let segment = nsText.substring(with: linesRange)
        let lines = segment.components(separatedBy: "\n")

        var newLines: [String] = []
        var number = 1
        for (index, line) in lines.enumerated() {
            if index == lines.count - 1 && line.isEmpty && segment.hasSuffix("\n") {
                newLines.append("")
                continue
            }
            if let match = line.range(of: #"^\d+\.\s"#, options: .regularExpression) {
                newLines.append(String(line[match.upperBound...]))
            } else {
                newLines.append("\(number). " + line)
                number += 1
            }
        }

        let replacement = newLines.joined(separator: "\n")
        if shouldChangeText(in: linesRange, replacementString: replacement) {
            textStorage?.replaceCharacters(in: linesRange, with: replacement)
            didChangeText()
            emitContentChange()
            TypewriterSoundEngine.shared.play(.keyStrike)
        }
    }

    public func insertPlainString(_ text: String) {
        let sel = selectedRange()
        if shouldChangeText(in: sel, replacementString: text) {
            let palette = VintageTheme.paperPalette(for: currentPaperStyle)
            let color = (currentRibbon == .redInk) ? palette.inkRed : palette.inkBlack
            let font = (typingAttributes[.font] as? NSFont) ?? VintageTheme.nsFont(choice: currentFontChoice, size: currentFontSize)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: color,
                .paragraphStyle: defaultParagraphStyleObject()
            ]
            let attributed = NSAttributedString(string: text, attributes: attrs)
            textStorage?.replaceCharacters(in: sel, with: attributed)
            let newPos = sel.location + (text as NSString).length
            setSelectedRange(NSRange(location: newPos, length: 0))
            didChangeText()
            emitContentChange()
        }
    }

    public func defaultParagraphStyleObject() -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 6.0
        style.paragraphSpacing = 4.0
        return style
    }

    public func refreshThemeAndTypography(paperStyle: PaperStyle, fontChoice: TypewriterFontChoice, fontSize: CGFloat) {
        self.currentPaperStyle = paperStyle
        self.currentFontChoice = fontChoice
        self.currentFontSize = fontSize

        let palette = VintageTheme.paperPalette(for: paperStyle)
        self.backgroundColor = .clear
        self.insertionPointColor = palette.inkRed

        if let storage = textStorage, storage.length > 0 {
            let fullRange = NSRange(location: 0, length: storage.length)
            storage.beginEditing()
            storage.enumerateAttributes(in: fullRange) { attrs, range, _ in
                // Remap black/red ribbon colors to match current paper palette
                let existingColor = attrs[.foregroundColor] as? NSColor
                let isRed = Self.isRedRibbonColor(existingColor)
                storage.addAttribute(.foregroundColor, value: isRed ? palette.inkRed : palette.inkBlack, range: range)

                // Preserve relative heading size & bold/italic traits while updating font family/size
                let oldFont = attrs[.font] as? NSFont
                let traits = oldFont.map { NSFontManager.shared.traits(of: $0) } ?? []
                let isBold = traits.contains(.boldFontMask)
                let isItalic = traits.contains(.italicFontMask)
                let wasHeading = (oldFont?.pointSize ?? fontSize) > fontSize + 2
                let targetSize = wasHeading ? fontSize + 5 : fontSize
                let newFont = VintageTheme.nsFont(choice: fontChoice, size: targetSize, bold: isBold, italic: isItalic)
                storage.addAttribute(.font, value: newFont, range: range)
                storage.addAttribute(.paragraphStyle, value: defaultParagraphStyleObject(), range: range)
            }
            storage.endEditing()
        }

        let activeColor = (currentRibbon == .redInk) ? palette.inkRed : palette.inkBlack
        typingAttributes = [
            .font: VintageTheme.nsFont(choice: fontChoice, size: fontSize),
            .foregroundColor: activeColor,
            .paragraphStyle: defaultParagraphStyleObject()
        ]
    }

    public func loadNoteContent(plainText: String, rtfData: Data?, paperStyle: PaperStyle, fontChoice: TypewriterFontChoice, fontSize: CGFloat) {
        self.currentPaperStyle = paperStyle
        self.currentFontChoice = fontChoice
        self.currentFontSize = fontSize

        let palette = VintageTheme.paperPalette(for: paperStyle)
        self.insertionPointColor = palette.inkRed

        let loadedAttributed: NSAttributedString?
        if let rtfData,
           let decoded = try? NSAttributedString(
               data: rtfData,
               options: [.documentType: NSAttributedString.DocumentType.rtf],
               documentAttributes: nil
           ) {
            loadedAttributed = decoded
        } else {
            loadedAttributed = nil
        }

        if let loadedAttributed, loadedAttributed.string == plainText {
            textStorage?.setAttributedString(loadedAttributed)
        } else {
            let attrs: [NSAttributedString.Key: Any] = [
                .font: VintageTheme.nsFont(choice: fontChoice, size: fontSize),
                .foregroundColor: palette.inkBlack,
                .paragraphStyle: defaultParagraphStyleObject()
            ]
            textStorage?.setAttributedString(NSAttributedString(string: plainText, attributes: attrs))
        }

        refreshThemeAndTypography(paperStyle: paperStyle, fontChoice: fontChoice, fontSize: fontSize)
        emitCursorPosition()
        emitFormattingState()
    }

    public func centerCaretIfTypewriterScrollingEnabled() {
        guard typewriterScrolling, let scrollView = enclosingScrollView, let layoutManager, let textContainer else {
            return
        }
        let sel = selectedRange()
        let glyphRange = layoutManager.glyphRange(forCharacterRange: NSRange(location: sel.location, length: 0), actualCharacterRange: nil)
        var caretRect = layoutManager.boundingRect(forGlyphRange: glyphRange, in: textContainer)
        caretRect.origin.y += textContainerInset.height

        let visibleHeight = scrollView.contentView.bounds.height
        let targetY = max(0, caretRect.midY - visibleHeight * 0.42)
        scrollView.contentView.scroll(to: NSPoint(x: 0, y: targetY))
        scrollView.reflectScrolledClipView(scrollView.contentView)
    }

    public func emitContentChange() {
        let plain = string
        var rtf: Data? = nil
        if let storage = textStorage, storage.length > 0 {
            rtf = try? storage.data(
                from: NSRange(location: 0, length: storage.length),
                documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf]
            )
        }
        onContentDidChange?(plain, rtf)
    }

    public func emitCursorPosition() {
        let pos = NoteStatistics.cursorPosition(in: string, utf16Offset: selectedRange().location)
        let caretY = computeCaretBottomYInScrollView()
        onCursorDidMove?(pos, caretY)
    }

    public func computeCaretBottomYInScrollView() -> CGFloat {
        guard let scrollView = enclosingScrollView, let layoutManager, let textContainer else {
            return textContainerInset.height + currentFontSize + 8
        }
        layoutManager.ensureLayout(for: textContainer)
        let sel = selectedRange()
        let nsText = string as NSString
        let rectInContainer: CGRect
        if nsText.length == 0 {
            let extra = layoutManager.extraLineFragmentRect
            rectInContainer = extra.height > 0 ? extra : CGRect(x: 0, y: 0, width: 10, height: currentFontSize + 8)
        } else if sel.location >= nsText.length && nsText.substring(from: nsText.length - 1) == "\n" {
            let extra = layoutManager.extraLineFragmentRect
            if extra.height > 0 {
                rectInContainer = extra
            } else {
                let lastGlyph = max(0, layoutManager.numberOfGlyphs - 1)
                rectInContainer = layoutManager.lineFragmentRect(forGlyphAt: lastGlyph, effectiveRange: nil)
            }
        } else {
            let charIdx = min(sel.location, max(0, nsText.length - 1))
            let glyphIdx = layoutManager.glyphIndexForCharacter(at: charIdx)
            rectInContainer = layoutManager.lineFragmentRect(forGlyphAt: glyphIdx, effectiveRange: nil)
        }

        let rectInTextView = CGRect(
            x: rectInContainer.origin.x + textContainerOrigin.x,
            y: rectInContainer.origin.y + textContainerOrigin.y,
            width: rectInContainer.width,
            height: rectInContainer.height
        )
        let rectInScroll = scrollView.convert(rectInTextView, from: self)
        return rectInScroll.maxY
    }

    public func emitFormattingState() {
        let sel = selectedRange()
        let attrs: [NSAttributedString.Key: Any]
        if sel.length > 0, let storage = textStorage, sel.location < storage.length {
            attrs = storage.attributes(at: sel.location, effectiveRange: nil)
        } else {
            attrs = typingAttributes
        }
        let font = attrs[.font] as? NSFont
        let traits = font.map { NSFontManager.shared.traits(of: $0) } ?? []
        let bold = traits.contains(.boldFontMask)
        let italic = traits.contains(.italicFontMask)
        let underline = ((attrs[.underlineStyle] as? Int) ?? 0) != 0
        let strike = ((attrs[.strikethroughStyle] as? Int) ?? 0) != 0
        let ribbon: RibbonColor = Self.isRedRibbonColor(attrs[.foregroundColor] as? NSColor) ? .redInk : .blackInk
        onFormattingStateDidChange?(bold, italic, underline, strike, ribbon)
    }

    private static func isRedRibbonColor(_ color: NSColor?) -> Bool {
        guard let rgb = color?.usingColorSpace(.sRGB) else { return false }
        return (rgb.redComponent - rgb.greenComponent) > 0.22 && (rgb.redComponent - rgb.blueComponent) > 0.22
    }
}

public struct TypewriterTextView: NSViewRepresentable {
    public let noteID: UUID
    public let plainText: String
    public let rtfData: Data?
    public let settings: AppSettings
    public let isEditable: Bool
    public let controller: EditorController
    public let onUpdate: (UUID, String, Data?) -> Void

    public init(
        noteID: UUID,
        plainText: String,
        rtfData: Data?,
        settings: AppSettings,
        isEditable: Bool,
        controller: EditorController,
        onUpdate: @escaping (UUID, String, Data?) -> Void
    ) {
        self.noteID = noteID
        self.plainText = plainText
        self.rtfData = rtfData
        self.settings = settings
        self.isEditable = isEditable
        self.controller = controller
        self.onUpdate = onUpdate
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    public func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder

        let textView = MechanicalNSTextView()
        textView.delegate = context.coordinator
        textView.isRichText = true
        textView.allowsUndo = true
        textView.usesFindBar = true
        textView.isIncrementalSearchingEnabled = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isContinuousSpellCheckingEnabled = settings.spellCheckEnabled
        textView.drawsBackground = false
        textView.textContainerInset = NSSize(width: 48, height: 28)
        textView.minSize = NSSize(width: 0, height: 340)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.widthTracksTextView = true

        context.coordinator.bindCallbacks(on: textView)
        controller.textView = textView

        scrollView.documentView = textView
        scrollView.contentView.postsBoundsChangedNotifications = true
        context.coordinator.observeScroll(scrollView: scrollView, textView: textView)

        context.coordinator.loadedNoteID = noteID
        context.coordinator.lastPaperStyle = settings.paperStyle
        context.coordinator.lastFontChoice = settings.fontChoice
        context.coordinator.lastFontSize = settings.fontSize

        textView.marginColumn = settings.marginColumn
        textView.puristMode = settings.puristMode
        textView.typewriterScrolling = settings.typewriterScrolling
        textView.isEditable = isEditable
        textView.loadNoteContent(
            plainText: plainText,
            rtfData: rtfData,
            paperStyle: settings.paperStyle,
            fontChoice: settings.fontChoice,
            fontSize: settings.fontSize
        )

        return scrollView
    }

    public func updateNSView(_ scrollView: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let textView = scrollView.documentView as? MechanicalNSTextView else { return }
        controller.textView = textView

        textView.marginColumn = settings.marginColumn
        textView.puristMode = settings.puristMode
        textView.typewriterScrolling = settings.typewriterScrolling
        textView.isEditable = isEditable
        textView.isContinuousSpellCheckingEnabled = settings.spellCheckEnabled

        if context.coordinator.loadedNoteID != noteID {
            context.coordinator.loadedNoteID = noteID
            context.coordinator.lastPaperStyle = settings.paperStyle
            context.coordinator.lastFontChoice = settings.fontChoice
            context.coordinator.lastFontSize = settings.fontSize
            textView.loadNoteContent(
                plainText: plainText,
                rtfData: rtfData,
                paperStyle: settings.paperStyle,
                fontChoice: settings.fontChoice,
                fontSize: settings.fontSize
            )
            // Scroll to top when switching sheets
            scrollView.contentView.scroll(to: .zero)
        } else if context.coordinator.lastPaperStyle != settings.paperStyle
            || context.coordinator.lastFontChoice != settings.fontChoice
            || context.coordinator.lastFontSize != settings.fontSize {
            context.coordinator.lastPaperStyle = settings.paperStyle
            context.coordinator.lastFontChoice = settings.fontChoice
            context.coordinator.lastFontSize = settings.fontSize
            textView.refreshThemeAndTypography(
                paperStyle: settings.paperStyle,
                fontChoice: settings.fontChoice,
                fontSize: settings.fontSize
            )
        }
    }

    @MainActor
    public final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: TypewriterTextView
        var loadedNoteID: UUID?
        var lastPaperStyle: PaperStyle?
        var lastFontChoice: TypewriterFontChoice?
        var lastFontSize: Double?

        var scrollObserver: NSObjectProtocol?

        init(parent: TypewriterTextView) {
            self.parent = parent
        }

        func observeScroll(scrollView: NSScrollView, textView: MechanicalNSTextView) {
            scrollObserver = NotificationCenter.default.addObserver(
                forName: NSView.boundsDidChangeNotification,
                object: scrollView.contentView,
                queue: .main
            ) { [weak textView] _ in
                Task { @MainActor in
                    textView?.emitCursorPosition()
                }
            }
        }

        func bindCallbacks(on textView: MechanicalNSTextView) {
            textView.onContentDidChange = { [weak self] plain, rtf in
                guard let self else { return }
                self.parent.onUpdate(self.parent.noteID, plain, rtf)
            }
            textView.onCursorDidMove = { [weak self] pos, caretY in
                guard let self else { return }
                self.parent.controller.cursorLine = pos.line
                self.parent.controller.cursorColumn = pos.column
                self.parent.controller.caretBottomYInScrollView = caretY
            }
            textView.onFormattingStateDidChange = { [weak self] bold, italic, underline, strike, ribbon in
                guard let self else { return }
                self.parent.controller.isBoldActive = bold
                self.parent.controller.isItalicActive = italic
                self.parent.controller.isUnderlineActive = underline
                self.parent.controller.isStrikethroughActive = strike
                if self.parent.controller.currentRibbon != ribbon {
                    self.parent.controller.currentRibbon = ribbon
                }
            }
            textView.onMarginBell = { [weak self] in
                guard let self else { return }
                self.parent.controller.bellFlashCounter += 1
            }
            textView.onCarriageReturn = { [weak self] in
                guard let self else { return }
                guard self.parent.settings.carriageAnimationEnabled else { return }
                withAnimation(.spring(response: 0.14, dampingFraction: 0.52)) {
                    self.parent.controller.carriageJoltOffset = -10
                }
                Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .milliseconds(90))
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.65)) {
                        self?.parent.controller.carriageJoltOffset = 0
                    }
                }
            }
            textView.onKeyStrikePulse = { [weak self] in
                guard let self else { return }
                guard self.parent.settings.carriageAnimationEnabled else { return }
                withAnimation(.linear(duration: 0.03)) {
                    self.parent.controller.carriageJoltOffset = -1.2
                }
                Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .milliseconds(35))
                    withAnimation(.linear(duration: 0.05)) {
                        self?.parent.controller.carriageJoltOffset = 0
                    }
                }
            }
            textView.onPuristBlocked = { [weak self] in
                self?.parent.controller.puristToastCounter += 1
            }
        }

        public func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? MechanicalNSTextView else { return }
            textView.emitContentChange()
            textView.emitCursorPosition()
            textView.centerCaretIfTypewriterScrollingEnabled()
        }

        public func textViewDidChangeSelection(_ notification: Notification) {
            guard let textView = notification.object as? MechanicalNSTextView else { return }
            textView.emitCursorPosition()
            textView.emitFormattingState()
        }
    }
}
