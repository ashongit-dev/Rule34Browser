import AppKit
import Foundation

guard CommandLine.arguments.count == 3 else {
    fatalError("Usage: generate-dmg-background.swift <mascot-svg> <png-output>")
}

let mascotURL = URL(fileURLWithPath: CommandLine.arguments[1])
let outputURL = URL(fileURLWithPath: CommandLine.arguments[2])
let size = NSSize(width: 720, height: 500)

guard let mascot = NSImage(contentsOf: mascotURL) else {
    fatalError("Unable to load mascot artwork at \(mascotURL.path)")
}
guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(size.width),
    pixelsHigh: Int(size.height),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
), let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
    fatalError("Unable to create installer background bitmap")
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = context

NSGradient(
    starting: NSColor(calibratedRed: 0.12, green: 0.12, blue: 0.22, alpha: 1),
    ending: NSColor(calibratedRed: 0.055, green: 0.065, blue: 0.12, alpha: 1)
)?.draw(in: NSBezierPath(rect: NSRect(origin: .zero, size: size)), angle: 90)

NSColor(calibratedRed: 0.8, green: 0.28, blue: 0.58, alpha: 0.09).setFill()
NSBezierPath(ovalIn: NSRect(x: 28, y: 318, width: 260, height: 260)).fill()
NSColor(calibratedRed: 0.35, green: 0.5, blue: 0.9, alpha: 0.08).setFill()
NSBezierPath(ovalIn: NSRect(x: 480, y: -70, width: 310, height: 310)).fill()

let title = "Install Rule34 Browser"
let subtitle = "Drag the app to Applications"
let footer = "Drop it in the Applications shortcut to install"

func drawCentered(_ text: String, y: CGFloat, font: NSFont, color: NSColor) {
    let attributes: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color
    ]
    let textSize = (text as NSString).size(withAttributes: attributes)
    (text as NSString).draw(
        at: NSPoint(x: (size.width - textSize.width) / 2, y: y),
        withAttributes: attributes
    )
}

drawCentered(
    title,
    y: 424,
    font: .systemFont(ofSize: 26, weight: .semibold),
    color: NSColor(calibratedWhite: 0.98, alpha: 1)
)
drawCentered(
    subtitle,
    y: 394,
    font: .systemFont(ofSize: 15, weight: .medium),
    color: NSColor(calibratedWhite: 0.78, alpha: 1)
)

let leftCard = NSRect(x: 82, y: 154, width: 148, height: 150)
let rightCard = NSRect(x: 490, y: 154, width: 148, height: 150)
NSColor(calibratedWhite: 1, alpha: 0.055).setFill()
NSBezierPath(roundedRect: leftCard, xRadius: 24, yRadius: 24).fill()
NSBezierPath(roundedRect: rightCard, xRadius: 24, yRadius: 24).fill()

mascot.draw(
    in: NSRect(x: 111, y: 182, width: 90, height: 90),
    from: .zero,
    operation: .sourceOver,
    fraction: 1
)

NSColor(calibratedRed: 0.92, green: 0.55, blue: 0.78, alpha: 0.95).setStroke()
let arrow = NSBezierPath()
arrow.lineWidth = 6
arrow.lineCapStyle = .round
arrow.move(to: NSPoint(x: 270, y: 229))
arrow.line(to: NSPoint(x: 438, y: 229))
arrow.move(to: NSPoint(x: 421, y: 246))
arrow.line(to: NSPoint(x: 438, y: 229))
arrow.line(to: NSPoint(x: 421, y: 212))
arrow.stroke()

let folderConfiguration = NSImage.SymbolConfiguration(paletteColors: [.systemBlue, .white])
if let folder = NSImage(
    systemSymbolName: "folder.fill",
    accessibilityDescription: "Applications"
)?.withSymbolConfiguration(folderConfiguration) {
    folder.draw(
        in: NSRect(x: 522, y: 189, width: 84, height: 72),
        from: .zero,
        operation: .sourceOver,
        fraction: 1
    )
}

drawCentered(
    footer,
    y: 50,
    font: .systemFont(ofSize: 13, weight: .medium),
    color: NSColor(calibratedWhite: 0.72, alpha: 1)
)

context.flushGraphics()
NSGraphicsContext.restoreGraphicsState()

guard let png = bitmap.representation(using: .png, properties: [:]) else {
    fatalError("Unable to encode installer background")
}
try png.write(to: outputURL, options: .atomic)
