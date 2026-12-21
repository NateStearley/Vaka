import CoreGraphics

/// The Vaka mark: a bindrune, runes joined into one shape as Norse carvers did.
///
/// It spells ᚢᛅᚴᛅ, "vaka" in the Younger Futhark, which wrote V with the U rune.
/// The left stave carries ᚢ and ᛅ, the right one ᚴ and ᛅ, and one long stroke
/// crosses both staves to make each ᛅ.
enum Rune {
    /// Stroke width that suits a mark `height` tall.
    static func lineWidth(height: CGFloat) -> CGFloat { height * 0.105 }

    /// Centre lines of the mark, fitted to `height` and centred on `center`. Y points up.
    static func path(center: CGPoint, height: CGFloat) -> CGPath {
        let path = CGMutablePath()
        // ᚢ: left stave, sloping roof, right stave.
        path.move(to: CGPoint(x: 2.0, y: 0))
        path.addLine(to: CGPoint(x: 2.0, y: 10))
        path.addLine(to: CGPoint(x: 6.0, y: 7.4))
        path.addLine(to: CGPoint(x: 6.0, y: 0))
        // ᛅ twice: a rising stroke across both staves.
        path.move(to: CGPoint(x: 0, y: 1.9))
        path.addLine(to: CGPoint(x: 8.0, y: 4.5))
        // ᚴ: a branch rising from the right stave.
        path.move(to: CGPoint(x: 6.0, y: 6.2))
        path.addLine(to: CGPoint(x: 8.6, y: 9.6))

        let bounds = path.boundingBoxOfPath
        let scale = height / bounds.height
        var transform = CGAffineTransform(translationX: center.x, y: center.y)
            .scaledBy(x: scale, y: scale)
            .translatedBy(x: -bounds.midX, y: -bounds.midY)
        return path.copy(using: &transform)!
    }
}
