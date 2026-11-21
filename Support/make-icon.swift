// Draws Altitude's app icon: a dusk sky, two mountain peaks and an "alt" key cap.
// AppIcon.icns in this folder is made from its output (iconutil, see README > Icon):
//   swift Support/make-icon.swift <output.png>
import AppKit

let size: CGFloat = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"

let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()
let ctx = NSGraphicsContext.current!.cgContext

// Apple's icon grid: an 824 pt rounded square centred on the 1024 canvas.
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)

// Soft shadow under the tile.
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: NSColor.black.withAlphaComponent(0.35).cgColor)
ctx.addPath(tilePath)
ctx.setFillColor(NSColor.black.cgColor)
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(tilePath)
ctx.clip()

// Sky: deep indigo at the top to a warm sunrise at the horizon.
let sky = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
    NSColor(red: 0.08, green: 0.10, blue: 0.30, alpha: 1).cgColor,
    NSColor(red: 0.24, green: 0.27, blue: 0.62, alpha: 1).cgColor,
    NSColor(red: 0.98, green: 0.55, blue: 0.42, alpha: 1).cgColor,
] as CFArray, locations: [0, 0.55, 1])!
ctx.drawLinearGradient(sky, start: CGPoint(x: 0, y: tile.maxY), end: CGPoint(x: 0, y: tile.minY + 180), options: [.drawsAfterEndLocation])

// A few stars.
ctx.setFillColor(NSColor.white.withAlphaComponent(0.8).cgColor)
for (x, y, r) in [(250.0, 820.0, 5.0), (380, 760, 3.5), (690, 850, 4.5), (800, 740, 3), (540, 880, 3)] {
    ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
}

// Back peak.
ctx.setFillColor(NSColor(red: 0.20, green: 0.22, blue: 0.48, alpha: 1).cgColor)
ctx.beginPath()
ctx.move(to: CGPoint(x: 80, y: 260))
ctx.addLine(to: CGPoint(x: 360, y: 560))
ctx.addLine(to: CGPoint(x: 520, y: 400))
ctx.addLine(to: CGPoint(x: 960, y: 260))
ctx.closePath()
ctx.fillPath()

// Front peak, the summit.
ctx.setFillColor(NSColor(red: 0.11, green: 0.12, blue: 0.30, alpha: 1).cgColor)
ctx.beginPath()
ctx.move(to: CGPoint(x: 220, y: 100))
ctx.addLine(to: CGPoint(x: 600, y: 700))
ctx.addLine(to: CGPoint(x: 980, y: 100))
ctx.closePath()
ctx.fillPath()

// Snow cap on the summit.
ctx.setFillColor(NSColor.white.cgColor)
ctx.beginPath()
ctx.move(to: CGPoint(x: 600, y: 700))
ctx.addLine(to: CGPoint(x: 503, y: 547))
ctx.addLine(to: CGPoint(x: 560, y: 580))
ctx.addLine(to: CGPoint(x: 605, y: 540))
ctx.addLine(to: CGPoint(x: 645, y: 585))
ctx.addLine(to: CGPoint(x: 697, y: 547))
ctx.closePath()
ctx.fillPath()
ctx.restoreGState()

// The "alt" key cap, bottom left, as if typed at the foot of the mountain.
let cap = CGRect(x: 170, y: 170, width: 300, height: 230)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 18, color: NSColor.black.withAlphaComponent(0.45).cgColor)
ctx.addPath(CGPath(roundedRect: cap, cornerWidth: 46, cornerHeight: 46, transform: nil))
ctx.setFillColor(NSColor(white: 0.86, alpha: 1).cgColor)
ctx.fillPath()
ctx.restoreGState()
let top = cap.insetBy(dx: 16, dy: 16).offsetBy(dx: 0, dy: 10)
ctx.addPath(CGPath(roundedRect: top, cornerWidth: 34, cornerHeight: 34, transform: nil))
ctx.setFillColor(NSColor.white.cgColor)
ctx.fillPath()

let style = NSMutableParagraphStyle()
style.alignment = .center
let font = NSFont.systemFont(ofSize: 112, weight: .semibold)
let text = NSAttributedString(string: "alt", attributes: [
    .font: font,
    .foregroundColor: NSColor(red: 0.11, green: 0.12, blue: 0.30, alpha: 1),
    .paragraphStyle: style,
])
let textHeight = text.size().height
text.draw(in: CGRect(x: top.minX, y: top.midY - textHeight / 2 + 4, width: top.width, height: textHeight))

image.unlockFocus()

let rep = NSBitmapImageRep(data: image.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("Wrote \(out)")
