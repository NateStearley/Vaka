import AppKit

/// The rune as a menu bar image. Its shape shows the state, since macOS picks the colour:
/// bare for normal sleep, outlined while paused, cut out of a solid tile while awake.
enum StatusIcon {
    static func image(for state: AwakeState) -> NSImage {
        let image = NSImage(size: NSSize(width: 20, height: 18), flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let tile = rect.insetBy(dx: 1, dy: 0.5)
            let height: CGFloat
            switch state {
            case .off, .nothingSelected:
                height = 14
            case .waitingForPower, .lowBattery:
                height = 9.5
                context.addPath(CGPath(
                    roundedRect: tile.insetBy(dx: 0.5, dy: 0.5), cornerWidth: 4, cornerHeight: 4, transform: nil))
                context.setLineWidth(1)
                context.strokePath()
            case .active:
                height = 11.5
                context.addPath(CGPath(roundedRect: tile, cornerWidth: 4.5, cornerHeight: 4.5, transform: nil))
                context.fillPath()
                context.setBlendMode(.destinationOut)
            }
            context.addPath(Rune.path(center: center, height: height))
            context.setLineWidth(max(1.3, Rune.lineWidth(height: height)))
            context.strokePath()
            return true
        }
        image.isTemplate = true
        return image
    }
}
