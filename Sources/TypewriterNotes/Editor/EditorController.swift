import AppKit
import Foundation
import Observation
import TypewriterNotesCore

@MainActor
@Observable
public final class EditorController {
    public weak var textView: MechanicalNSTextView?

    public var currentRibbon: RibbonColor = .blackInk {
        didSet {
            textView?.applyRibbonColor(currentRibbon)
        }
    }

    public var cursorLine: Int = 1
    public var cursorColumn: Int = 1
    public var caretBottomYInScrollView: CGFloat = 54
    public var isBoldActive: Bool = false
    public var isItalicActive: Bool = false
    public var isUnderlineActive: Bool = false
    public var isStrikethroughActive: Bool = false

    public var bellFlashCounter: Int = 0
    public var carriageJoltOffset: CGFloat = 0
    public var puristToastCounter: Int = 0

    public init() {}

    public func toggleRibbon() {
        currentRibbon = (currentRibbon == .blackInk) ? .redInk : .blackInk
        TypewriterSoundEngine.shared.play(.tabStop)
    }

    public func toggleBold() {
        textView?.toggleFontTrait(.boldFontMask)
    }

    public func toggleItalic() {
        textView?.toggleFontTrait(.italicFontMask)
    }

    public func toggleUnderline() {
        textView?.toggleUnderline()
    }

    public func toggleStrikethrough() {
        textView?.toggleStrikethrough()
    }

    public func toggleHeading() {
        textView?.toggleHeadingOnCurrentLine()
    }

    public func toggleChecklist() {
        textView?.toggleLinePrefix("☐ ", alternatePrefix: "☑ ")
    }

    public func toggleBulletList() {
        textView?.toggleLinePrefix("• ")
    }

    public func toggleNumberedList() {
        textView?.toggleNumberedList()
    }

    public func insertDateStamp() {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy — h:mm a"
        let stamp = formatter.string(from: Date()).uppercased()
        textView?.insertPlainString(stamp)
        TypewriterSoundEngine.shared.play(.keyStrike)
    }

    public func insertDivider() {
        textView?.insertPlainString("\n────────────────────────────────────────\n")
        TypewriterSoundEngine.shared.play(.carriageReturn)
    }

    public func showFindBar() {
        guard let textView else { return }
        let item = NSMenuItem()
        item.tag = NSTextFinder.Action.showFindInterface.rawValue
        textView.performFindPanelAction(item)
    }

    public func focusEditor() {
        guard let textView else { return }
        textView.window?.makeFirstResponder(textView)
    }
}
