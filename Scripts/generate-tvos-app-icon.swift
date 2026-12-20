import AppKit
import Foundation

guard CommandLine.arguments.count == 4 else {
    fatalError("Usage: generate-tvos-app-icon.swift <svg> <brand-assets-directory> <website-icon-png>")
}

let sourceURL = URL(fileURLWithPath: CommandLine.arguments[1])
let brandAssetsURL = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
let websiteIconURL = URL(fileURLWithPath: CommandLine.arguments[3])

guard let mascot = NSImage(contentsOf: sourceURL) else {
    fatalError("Unable to load the mascot SVG.")
}

func writeJSON(_ value: Any, to url: URL) throws {
    let data = try JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys])
    try data.write(to: url, options: .atomic)
}

func renderPNG(width: Int, height: Int, draw: (CGFloat) -> Void) throws -> Data {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: width,
        pixelsHigh: height,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
        fatalError("Unable to create an app icon image.")
    }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    draw(CGFloat(width) / 400)
    context.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()

    guard let data = bitmap.representation(using: .png, properties: [:]) else {
        fatalError("Unable to encode an app icon image.")
    }
    return data
}

func iconJSON(width: Int, height: Int) -> [String: Any] {
    let layerNames = ["Foreground", "Background"]
    return [
        "info": ["author": "xcode", "version": 1],
        "layers": layerNames.map { ["filename": "\($0).imagestacklayer"] },
        "properties": ["canvasSize": ["width": width, "height": height]]
    ]
}

func layerJSON(width: Int, height: Int) -> [String: Any] {
    [
        "info": ["author": "xcode", "version": 1],
        "properties": [
            "frame-size": ["width": width, "height": height],
            "frame-center": ["x": width / 2, "y": height / 2]
        ]
    ]
}

func imageSetJSON(filename: String) -> [String: Any] {
    [
        "info": ["author": "xcode", "version": 1],
        "images": [
            ["filename": filename, "idiom": "tv", "scale": "1x"],
            ["filename": filename.replacingOccurrences(of: ".png", with: "@2x.png"), "idiom": "tv", "scale": "2x"]
        ]
    ]
}

func drawBackground(in rect: NSRect, scale: CGFloat) {
    let gradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.16, green: 0.14, blue: 0.26, alpha: 1),
        NSColor(calibratedRed: 0.07, green: 0.08, blue: 0.13, alpha: 1)
    ])!
    gradient.draw(in: rect, angle: 25)

    NSColor(calibratedRed: 0.93, green: 0.38, blue: 0.67, alpha: 0.22).setFill()
    NSBezierPath(ovalIn: NSRect(x: 35 * scale, y: 15 * scale, width: 210 * scale, height: 210 * scale)).fill()
}

func drawForeground(in rect: NSRect, scale: CGFloat) {
    mascot.draw(
        in: NSRect(x: 12 * scale, y: 8 * scale, width: 224 * scale, height: 224 * scale),
        from: .zero,
        operation: .sourceOver,
        fraction: 1
    )

    let title = NSAttributedString(
        string: "RULE34",
        attributes: [
            .font: NSFont.systemFont(ofSize: 27 * scale, weight: .heavy),
            .foregroundColor: NSColor.white
        ]
    )
    let subtitle = NSAttributedString(
        string: "BROWSER",
        attributes: [
            .font: NSFont.systemFont(ofSize: 19 * scale, weight: .semibold),
            .foregroundColor: NSColor(calibratedRed: 1, green: 0.68, blue: 0.82, alpha: 1)
        ]
    )
    let platform = NSAttributedString(
        string: "APPLE TV",
        attributes: [
            .font: NSFont.systemFont(ofSize: 11 * scale, weight: .medium),
            .foregroundColor: NSColor(calibratedWhite: 0.84, alpha: 1)
        ]
    )

    title.draw(at: NSPoint(x: 252 * scale, y: 132 * scale))
    subtitle.draw(at: NSPoint(x: 254 * scale, y: 101 * scale))

    let divider = NSBezierPath()
    divider.move(to: NSPoint(x: 254 * scale, y: 89 * scale))
    divider.line(to: NSPoint(x: 369 * scale, y: 89 * scale))
    divider.lineWidth = 2 * scale
    NSColor(calibratedRed: 0.93, green: 0.38, blue: 0.67, alpha: 0.9).setStroke()
    divider.stroke()
    platform.draw(at: NSPoint(x: 254 * scale, y: 68 * scale))
}

func writeLayerImages(to layerURL: URL, width: Int, height: Int, draw: (NSRect, CGFloat) -> Void) throws {
    let imageSetURL = layerURL.appendingPathComponent("Content.imageset", isDirectory: true)
    try FileManager.default.createDirectory(at: imageSetURL, withIntermediateDirectories: true)

    let baseName = layerURL.deletingPathExtension().lastPathComponent
    let filenames = ["\(baseName).png", "\(baseName)@2x.png"]
    for (index, filename) in filenames.enumerated() {
        let multiplier = index + 1
        let imageWidth = width * multiplier
        let imageHeight = height * multiplier
        let image = try renderPNG(width: imageWidth, height: imageHeight) { scale in
            draw(NSRect(x: 0, y: 0, width: CGFloat(imageWidth), height: CGFloat(imageHeight)), scale)
        }
        try image.write(to: imageSetURL.appendingPathComponent(filename), options: .atomic)
    }

    try writeJSON(imageSetJSON(filename: filenames[0]), to: imageSetURL.appendingPathComponent("Contents.json"))
    try writeJSON(layerJSON(width: width, height: height), to: layerURL.appendingPathComponent("Contents.json"))
}

func writeIconStack(named name: String, width: Int, height: Int) throws {
    let stackURL = brandAssetsURL.appendingPathComponent(name, isDirectory: true)
    try FileManager.default.createDirectory(at: stackURL, withIntermediateDirectories: true)
    try writeJSON(iconJSON(width: width, height: height), to: stackURL.appendingPathComponent("Contents.json"))

    let foregroundURL = stackURL.appendingPathComponent("Foreground.imagestacklayer", isDirectory: true)
    try writeLayerImages(to: foregroundURL, width: width, height: height, draw: drawForeground)

    let backgroundURL = stackURL.appendingPathComponent("Background.imagestacklayer", isDirectory: true)
    try writeLayerImages(to: backgroundURL, width: width, height: height) { rect, _ in
        drawBackground(in: rect, scale: rect.width / 400)
    }
}

let iconSizes = [
    ("App Icon.imagestack", 400, 240),
    ("App Icon - App Store.imagestack", 1280, 768)
]

try FileManager.default.createDirectory(at: brandAssetsURL, withIntermediateDirectories: true)
try writeJSON([
    "info": ["author": "xcode", "version": 1],
    "assets": iconSizes.map { name, width, height in
        [
            "filename": name,
            "idiom": "tv",
            "role": "primary-app-icon",
            "size": "\(width)x\(height)"
        ]
    }
], to: brandAssetsURL.appendingPathComponent("Contents.json"))

for (name, width, height) in iconSizes {
    try writeIconStack(named: name, width: width, height: height)
}

let squareIcon = try renderPNG(width: 1024, height: 1024) { _ in
    mascot.draw(
        in: NSRect(x: 0, y: 0, width: 1024, height: 1024),
        from: .zero,
        operation: .copy,
        fraction: 1
    )
}
try FileManager.default.createDirectory(
    at: websiteIconURL.deletingLastPathComponent(),
    withIntermediateDirectories: true
)
try squareIcon.write(to: websiteIconURL, options: .atomic)
