import AppKit
import Foundation

// Generates a vintage typewriter AppIcon.iconset using CoreGraphics/AppKit
let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.iconset"
let fm = FileManager.default
try? fm.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func drawIcon(size: Int) -> Data? {
    let s = CGFloat(size)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: s, height: s)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    // Rounded walnut/cast-iron base
    let bgRect = NSRect(x: s * 0.04, y: s * 0.04, width: s * 0.92, height: s * 0.92)
    let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: s * 0.21, yRadius: s * 0.21)
    let grad = NSGradient(
        starting: NSColor(calibratedRed: 0.22, green: 0.18, blue: 0.14, alpha: 1),
        ending: NSColor(calibratedRed: 0.11, green: 0.09, blue: 0.075, alpha: 1)
    )
    grad?.draw(in: bgPath, angle: -90)

    // Aged brass outer trim
    NSColor(calibratedRed: 0.78, green: 0.61, blue: 0.29, alpha: 0.9).setStroke()
    bgPath.lineWidth = max(1.5, s * 0.022)
    bgPath.stroke()

    // Cotton paper sheet rising from platen
    let paperRect = NSRect(x: s * 0.23, y: s * 0.42, width: s * 0.54, height: s * 0.44)
    let paperPath = NSBezierPath(roundedRect: paperRect, xRadius: s * 0.02, yRadius: s * 0.02)
    NSColor(calibratedRed: 0.96, green: 0.93, blue: 0.86, alpha: 1).setFill()
    paperPath.fill()

    // Red margin line & typed ink lines on paper
    NSColor(calibratedRed: 0.72, green: 0.24, blue: 0.22, alpha: 0.65).setFill()
    NSBezierPath(rect: NSRect(x: s * 0.29, y: s * 0.45, width: max(1, s * 0.01), height: s * 0.38)).fill()

    NSColor(calibratedRed: 0.15, green: 0.13, blue: 0.11, alpha: 0.85).setFill()
    for i in 0..<4 {
        let y = s * (0.74 - CGFloat(i) * 0.068)
        let w = s * (i == 3 ? 0.22 : (i == 0 ? 0.34 : 0.38))
        NSBezierPath(roundedRect: NSRect(x: s * 0.33, y: y, width: w, height: max(1, s * 0.022)), xRadius: s * 0.01, yRadius: s * 0.01).fill()
    }

    // Rubber platen roller bar
    let platenRect = NSRect(x: s * 0.14, y: s * 0.37, width: s * 0.72, height: s * 0.08)
    let platenPath = NSBezierPath(roundedRect: platenRect, xRadius: s * 0.03, yRadius: s * 0.03)
    NSColor(calibratedRed: 0.13, green: 0.12, blue: 0.11, alpha: 1).setFill()
    platenPath.fill()
    NSColor(calibratedRed: 0.78, green: 0.61, blue: 0.29, alpha: 0.85).setStroke()
    platenPath.lineWidth = max(1, s * 0.012)
    platenPath.stroke()

    // Typewriter cast-iron chassis lower body
    let bodyRect = NSRect(x: s * 0.16, y: s * 0.14, width: s * 0.68, height: s * 0.24)
    let bodyPath = NSBezierPath(roundedRect: bodyRect, xRadius: s * 0.05, yRadius: s * 0.05)
    NSColor(calibratedRed: 0.20, green: 0.17, blue: 0.14, alpha: 1).setFill()
    bodyPath.fill()
    NSColor(calibratedRed: 0.78, green: 0.61, blue: 0.29, alpha: 0.7).setStroke()
    bodyPath.lineWidth = max(1, s * 0.012)
    bodyPath.stroke()

    // Round vintage typewriter keys (2 rows)
    let keyRows: [(y: CGFloat, count: Int)] = [(0.28, 6), (0.20, 5)]
    for row in keyRows {
        let spacing = s * 0.095
        let totalW = CGFloat(row.count - 1) * spacing
        let startX = s * 0.5 - totalW * 0.5
        for c in 0..<row.count {
            let cx = startX + CGFloat(c) * spacing
            let cy = s * row.y
            let r = s * 0.032
            let keyPath = NSBezierPath(ovalIn: NSRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
            NSColor(calibratedRed: 0.94, green: 0.89, blue: 0.79, alpha: 1).setFill()
            keyPath.fill()
            NSColor(calibratedRed: 0.78, green: 0.61, blue: 0.29, alpha: 1).setStroke()
            keyPath.lineWidth = max(1, s * 0.009)
            keyPath.stroke()
        }
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

let specs: [(name: String, px: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for spec in specs {
    if let data = drawIcon(size: spec.px) {
        try? data.write(to: URL(fileURLWithPath: outDir).appendingPathComponent(spec.name))
    }
}
