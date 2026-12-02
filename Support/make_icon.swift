// Draws the app icon: swift make_icon.swift <output.png>
import AppKit

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSColor(red: 0.98, green: 0.985, blue: 0.99, alpha: 1).setFill()
NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185).fill()

let blue = NSColor(red: 0.10, green: 0.33, blue: 0.80, alpha: 1)
let red = NSColor(red: 0.82, green: 0.14, blue: 0.18, alpha: 1)
blue.withAlphaComponent(0.3).setFill()
NSRect(x: 292, y: 512, width: 220, height: 220).fill()
func stroke(_ color: NSColor, _ points: [(CGFloat, CGFloat)]) {
    let path = NSBezierPath()
    path.lineWidth = 34
    path.lineCapStyle = .round
    path.move(to: NSPoint(x: points[0].0, y: points[0].1))
    for p in points.dropFirst() { path.line(to: NSPoint(x: p.0, y: p.1)) }
    color.setStroke()
    path.stroke()
}
stroke(blue, [(292, 512), (292, 732), (512, 732), (512, 512)])
stroke(red, [(292, 512), (512, 512)])
stroke(red, [(512, 512), (732, 512), (732, 292)])
NSColor(red: 0.16, green: 0.18, blue: 0.24, alpha: 1).setFill()
for x in [292.0, 512, 732] { for y in [292.0, 512, 732] {
    NSBezierPath(ovalIn: NSRect(x: x - 40, y: y - 40, width: 80, height: 80)).fill()
} }
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
