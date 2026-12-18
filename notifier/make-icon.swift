import AppKit

let size: CGFloat = 1024
let img = NSImage(size: NSSize(width: size, height: size))
img.lockFocus()
let ctx = NSGraphicsContext.current!.cgContext

// Rounded-square base with a deep plum -> night gradient
let inset: CGFloat = 100
let rect = CGRect(x: inset, y: inset, width: size - 2*inset, height: size - 2*inset)
let path = CGPath(roundedRect: rect, cornerWidth: 185, cornerHeight: 185, transform: nil)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 30, color: NSColor.black.withAlphaComponent(0.45).cgColor)
ctx.addPath(path); ctx.setFillColor(NSColor.black.cgColor); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState(); ctx.addPath(path); ctx.clip()
let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
  NSColor(red: 0.20, green: 0.13, blue: 0.24, alpha: 1).cgColor,
  NSColor(red: 0.07, green: 0.07, blue: 0.11, alpha: 1).cgColor] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(grad, start: CGPoint(x: inset, y: size - inset), end: CGPoint(x: size - inset, y: inset), options: [])
// soft warm glow
let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
  NSColor(red: 0.84, green: 0.69, blue: 0.53, alpha: 0.35).cgColor,
  NSColor(red: 0.84, green: 0.69, blue: 0.53, alpha: 0).cgColor] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 470, y: 500), startRadius: 0, endCenter: CGPoint(x: 470, y: 500), endRadius: 420, options: [])
ctx.restoreGState()

let gold = NSColor(red: 0.95, green: 0.78, blue: 0.56, alpha: 1).cgColor

// ">" chevron
ctx.setStrokeColor(gold); ctx.setLineWidth(78); ctx.setLineCap(.round); ctx.setLineJoin(.round)
ctx.move(to: CGPoint(x: 300, y: 650)); ctx.addLine(to: CGPoint(x: 470, y: 500)); ctx.addLine(to: CGPoint(x: 300, y: 350))
ctx.strokePath()
// cursor bar
ctx.setFillColor(NSColor(white: 0.92, alpha: 1).cgColor)
ctx.fill(CGRect(x: 530, y: 322, width: 190, height: 62))

// four-point sparkle, top right
func sparkle(_ c: CGPoint, _ r: CGFloat, _ color: CGColor) {
  let p = CGMutablePath(); let k = r * 0.22
  p.move(to: CGPoint(x: c.x, y: c.y + r))
  p.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: CGPoint(x: c.x + k, y: c.y + k))
  p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: CGPoint(x: c.x + k, y: c.y - k))
  p.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: CGPoint(x: c.x - k, y: c.y - k))
  p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: CGPoint(x: c.x - k, y: c.y + k))
  ctx.addPath(p); ctx.setFillColor(color); ctx.fillPath()
}
sparkle(CGPoint(x: 700, y: 680), 120, gold)
sparkle(CGPoint(x: 805, y: 560), 48, NSColor(white: 1, alpha: 0.85).cgColor)

img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
