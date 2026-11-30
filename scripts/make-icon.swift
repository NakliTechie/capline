// Draws the Capline app icon: one screenshot card hanging by a small cap
// from a thin line, on a warm amber tile. Flat shapes, no photo detail, so it
// reads at 16 px as well as at 1024 px.
// Usage: swift scripts/make-icon.swift out.png
import AppKit

let size: CGFloat = 1024
let out = CommandLine.arguments.dropFirst().first ?? "icon.png"

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: a)
}

func shadow(_ alpha: CGFloat, blur: CGFloat, y: CGFloat) {
    let s = NSShadow()
    s.shadowColor = color(70, 40, 5, alpha)
    s.shadowBlurRadius = blur
    s.shadowOffset = NSSize(width: 0, height: y)
    s.set()
}

let ink = color(90, 58, 14)

// Body, following the macOS icon grid: 824 pt square, 100 pt margin.
let body = NSRect(x: 100, y: 100, width: 824, height: 824)
let tile = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)

ctx.saveGState()
shadow(0.28, blur: 26, y: -12)
color(238, 150, 48).setFill()
tile.fill()
ctx.restoreGState()

ctx.saveGState()
tile.addClip()
NSGradient(colors: [color(255, 200, 98), color(240, 152, 50)])!.draw(in: body, angle: -90)

// The line, sagging a little toward the middle.
let left = NSPoint(x: 100, y: 742), right = NSPoint(x: 924, y: 742)
let sag = NSPoint(x: 512, y: 662)
func lineY(_ x: CGFloat) -> CGFloat {
    let t = (x - left.x) / (right.x - left.x)
    return (1 - t) * (1 - t) * left.y + 2 * (1 - t) * t * sag.y + t * t * right.y
}
let line = NSBezierPath()
line.move(to: left)
line.curve(to: right,
           controlPoint1: NSPoint(x: left.x + (sag.x - left.x) * 2 / 3, y: left.y + (sag.y - left.y) * 2 / 3),
           controlPoint2: NSPoint(x: right.x + (sag.x - right.x) * 2 / 3, y: right.y + (sag.y - right.y) * 2 / 3))
line.lineWidth = 16
line.lineCapStyle = .round
ink.setStroke()
line.stroke()

// The card hangs near the line's lowest point, tilted a few degrees. The
// hook sits left of the stem, so the hang point is shifted left by the hook's
// radius to keep the card centred on the tile.
let hookRadius: CGFloat = 38
let hangX: CGFloat = 512 - hookRadius
let hangY = lineY(hangX)
let cardSize = NSSize(width: 392, height: 404)
let gap: CGFloat = 56

ctx.saveGState()
ctx.translateBy(x: hangX, y: hangY)
ctx.rotate(by: 6 * .pi / 180)

// The cap: a small hook over the line, with a stem down to the card.
let cap = NSBezierPath()
cap.appendArc(withCenter: NSPoint(x: 0, y: 0), radius: hookRadius, startAngle: 180, endAngle: 0, clockwise: true)
cap.move(to: NSPoint(x: hookRadius, y: 0))
cap.line(to: NSPoint(x: hookRadius, y: -gap + 6))
cap.lineWidth = 20
cap.lineCapStyle = .round
ink.setStroke()
cap.stroke()

let card = NSRect(x: -cardSize.width / 2 + hookRadius, y: -gap - cardSize.height, width: cardSize.width, height: cardSize.height)
let cardPath = NSBezierPath(roundedRect: card, xRadius: 30, yRadius: 30)
ctx.saveGState()
shadow(0.30, blur: 22, y: -14)
NSColor.white.setFill()
cardPath.fill()
ctx.restoreGState()
cardPath.lineWidth = 12
ink.setStroke()
cardPath.stroke()

// The screenshot inside the card: a picture block and a caption bar.
let picture = NSRect(x: card.minX + 40, y: card.maxY - 40 - 226, width: card.width - 80, height: 226)
color(251, 217, 166).setFill()
NSBezierPath(roundedRect: picture, xRadius: 14, yRadius: 14).fill()
color(224, 181, 122).setFill()
NSBezierPath(roundedRect: NSRect(x: card.minX + 40, y: picture.minY - 42 - 30, width: 196, height: 30),
             xRadius: 15, yRadius: 15).fill()
ctx.restoreGState()

ctx.restoreGState()

// Top-lit rim on the tile.
tile.lineWidth = 4
ctx.saveGState()
tile.addClip()
color(255, 255, 255, 0.35).setStroke()
tile.stroke()
ctx.restoreGState()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
