// Draws the app icon. Built by build.sh together with Sources/Vaka/Rune.swift.
// Usage: make-icon <output.iconset>
import AppKit

let output = URL(filePath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

func draw(_ pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let context = NSGraphicsContext.current!.cgContext
    context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)

    // Dark stone tile.
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186)
    NSGradient(starting: NSColor(red: 0.09, green: 0.11, blue: 0.13, alpha: 1),
               ending: NSColor(red: 0.21, green: 0.25, blue: 0.28, alpha: 1))!.draw(in: tile, angle: 90)

    // The rune, lit like an ember.
    let height: CGFloat = 480
    context.addPath(Rune.path(center: CGPoint(x: 512, y: 512), height: height))
    context.setLineWidth(Rune.lineWidth(height: height))
    context.setLineCap(.butt)
    context.setLineJoin(.miter)
    context.replacePathWithStrokedPath()
    context.clip()
    NSGradient(starting: NSColor(red: 0.98, green: 0.55, blue: 0.20, alpha: 1),
               ending: NSColor(red: 1.0, green: 0.82, blue: 0.45, alpha: 1))!
        .draw(in: NSRect(x: 100, y: 200, width: 824, height: 624), angle: 90)
    return rep.representation(using: .png, properties: [:])!
}

for size in [16, 32, 128, 256, 512] {
    try draw(size).write(to: output.appending(path: "icon_\(size)x\(size).png"))
    try draw(size * 2).write(to: output.appending(path: "icon_\(size)x\(size)@2x.png"))
}
