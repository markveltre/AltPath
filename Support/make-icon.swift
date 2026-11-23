// Draws AltPath's app icon, "Option path": the Mac Option key symbol (⌥) drawn as a route,
// its main stroke lit in teal and ending in a bright dot, over a dark tile.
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
let background = CGGradient(colorsSpace: space, colors: [c(0.10, 0.11, 0.14), c(0.06, 0.07, 0.09)] as CFArray, locations: nil)!
ctx.drawLinearGradient(background, start: CGPoint(x: 0, y: tile.maxY), end: CGPoint(x: 0, y: tile.minY), options: [])

// The design is laid out on a 120-unit square (y down), scaled onto the tile.
let unit = tile.width / 120
func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: tile.minX + x * unit, y: tile.maxY - y * unit) }
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
ctx.setLineWidth(10 * unit)

// The Option key's short top-right bar, unlit.
ctx.setStrokeColor(c(0.23, 0.25, 0.30))
ctx.move(to: p(70, 40)); ctx.addLine(to: p(96, 40))
ctx.strokePath()

// The lit route: in from the left, down the diagonal, out to the right.
let teal = c(0.36, 0.79, 0.65)
ctx.saveGState()
ctx.setShadow(offset: .zero, blur: 60, color: c(0.36, 0.79, 0.65, 0.65))
ctx.setStrokeColor(teal)
ctx.move(to: p(22, 40)); ctx.addLine(to: p(46, 40)); ctx.addLine(to: p(72, 80)); ctx.addLine(to: p(92, 80))
ctx.strokePath()
ctx.restoreGState()

// Where the route ends: the command.
ctx.saveGState()
ctx.setShadow(offset: .zero, blur: 50, color: c(0.62, 0.88, 0.80, 0.9))
ctx.setFillColor(c(0.62, 0.88, 0.80))
let end = p(97, 80)
ctx.fillEllipse(in: CGRect(x: end.x - 10 * unit, y: end.y - 10 * unit, width: 20 * unit, height: 20 * unit))
ctx.restoreGState()
ctx.restoreGState()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("Wrote \(out)")
