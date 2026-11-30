import AppKit

/// The menu bar glyph: the app icon's drawing reduced to a template image.
/// One card hangs by a small cap from a sagging line, tilted a few degrees.
/// The card is filled while copied images are hung and outlined otherwise.
enum StatusGlyph {
    static let size = NSSize(width: 18, height: 18)

    static func image(filled: Bool) -> NSImage {
        let image = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            NSColor.black.set()

            // The line: a quadratic sag from edge to edge.
            let left = NSPoint(x: 0.75, y: 15), right = NSPoint(x: 17.25, y: 15)
            let control = NSPoint(x: 9, y: 12)
            func lineY(_ x: CGFloat) -> CGFloat {
                let t = (x - left.x) / (right.x - left.x)
                return (1 - t) * (1 - t) * left.y + 2 * (1 - t) * t * control.y + t * t * right.y
            }
            let line = NSBezierPath()
            line.move(to: left)
            line.curve(to: right,
                       controlPoint1: NSPoint(x: left.x + (control.x - left.x) * 2 / 3, y: left.y + (control.y - left.y) * 2 / 3),
                       controlPoint2: NSPoint(x: right.x + (control.x - right.x) * 2 / 3, y: right.y + (control.y - right.y) * 2 / 3))
            line.lineWidth = 1.3
            line.lineCapStyle = .round
            line.stroke()

            // The hook sits left of the stem, so the hang point moves left by
            // the hook's radius to keep the card centred.
            let hook: CGFloat = 1.6
            let hangX = 9 - hook
            ctx.translateBy(x: hangX, y: lineY(hangX))
            ctx.rotate(by: 6 * .pi / 180)

            let cap = NSBezierPath()
            cap.appendArc(withCenter: .zero, radius: hook, startAngle: 180, endAngle: 0, clockwise: true)
            cap.line(to: NSPoint(x: hook, y: -2.2))
            cap.lineWidth = 1.5
            cap.lineCapStyle = .round
            cap.stroke()

            let card = NSRect(x: hook - 4.1, y: -2.2 - 8.6, width: 8.2, height: 8.6)
            let picture = NSRect(x: card.minX + 2, y: card.maxY - 2 - 3.2, width: card.width - 4, height: 3.2)
            if filled {
                NSBezierPath(roundedRect: card, xRadius: 1.6, yRadius: 1.6).fill()
                ctx.setBlendMode(.destinationOut)
                NSBezierPath(roundedRect: picture, xRadius: 0.6, yRadius: 0.6).fill()
                ctx.setBlendMode(.normal)
            } else {
                let outline = NSBezierPath(roundedRect: card.insetBy(dx: 0.7, dy: 0.7), xRadius: 1.2, yRadius: 1.2)
                outline.lineWidth = 1.4
                outline.stroke()
                NSBezierPath(roundedRect: picture, xRadius: 0.6, yRadius: 0.6).fill()
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}
