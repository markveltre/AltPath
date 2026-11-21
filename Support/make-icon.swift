// Draws Altitude's app icon, "KeyTip": the glowing yellow letter badge Altitude puts on
// Excel's ribbon, over a dark spreadsheet grid.
// AppIcon.icns in this folder is made from its output (iconutil, see README > Icon):
//   swift Support/make-icon.swift <output.png>
import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"
let space = CGColorSpaceCreateDeviceRGB()
func c(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor { CGColor(red: r, green: g, blue: b, alpha: a) }

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4,
                           hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext

// Apple's icon grid: an 824 pt rounded square centred on the 1024 canvas, with a soft shadow.
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: c(0, 0, 0, 0.35))
ctx.addPath(tilePath)
ctx.setFillColor(c(0, 0, 0))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(tilePath)
ctx.clip()

// Dark background with a faint spreadsheet grid.
let background = CGGradient(colorsSpace: space, colors: [c(0.07, 0.09, 0.14), c(0.13, 0.17, 0.26)] as CFArray, locations: nil)!
ctx.drawLinearGradient(background, start: CGPoint(x: 0, y: tile.maxY), end: CGPoint(x: 0, y: tile.minY), options: [])
ctx.setStrokeColor(c(1, 1, 1, 0.07))
ctx.setLineWidth(4)
for x in stride(from: CGFloat(100), to: 924, by: 103) {
    ctx.move(to: CGPoint(x: x, y: 100)); ctx.addLine(to: CGPoint(x: x, y: 924))
}
for y in stride(from: CGFloat(100), to: 924, by: 69) {
    ctx.move(to: CGPoint(x: 100, y: y)); ctx.addLine(to: CGPoint(x: 924, y: y))
}
ctx.strokePath()

// The glowing badge and its pointer.
let yellow = c(1.0, 0.83, 0.24)
let badge = CGRect(x: 262, y: 300, width: 500, height: 440)
ctx.saveGState()
ctx.setShadow(offset: .zero, blur: 90, color: c(1.0, 0.80, 0.20, 0.75))
ctx.addPath(CGPath(roundedRect: badge, cornerWidth: 90, cornerHeight: 90, transform: nil))
ctx.setFillColor(yellow)
ctx.fillPath()
ctx.restoreGState()
ctx.beginPath()
ctx.move(to: CGPoint(x: 462, y: 300)); ctx.addLine(to: CGPoint(x: 512, y: 236)); ctx.addLine(to: CGPoint(x: 562, y: 300))
ctx.closePath()
ctx.setFillColor(yellow)
ctx.fillPath()

// The letter, in the rounded system font.
var font = NSFont.systemFont(ofSize: 380, weight: .black)
if let rounded = font.fontDescriptor.withDesign(.rounded) { font = NSFont(descriptor: rounded, size: 380) ?? font }
let letter = NSAttributedString(string: "A", attributes: [.font: font, .foregroundColor: NSColor(red: 0.07, green: 0.09, blue: 0.14, alpha: 1)])
let size = letter.size()
letter.draw(at: CGPoint(x: 512 - size.width / 2, y: 515 - size.height / 2))
ctx.restoreGState()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("Wrote \(out)")
