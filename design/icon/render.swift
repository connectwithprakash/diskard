import AppKit

let paths = [
  "M 199 218 Q199 192 225 192 H327 V832 H225 Q199 832 199 806 Z",
  "M365 192 H510 A320 320 0 0 1 777 336 L665 401 A190 190 0 0 0 510 322 H365 Z",
  "M796 369 A320 320 0 0 1 796 655 L684 590 A190 190 0 0 0 684 434 Z",
  "M777 688 A320 320 0 0 1 510 832 H365 V702 H510 A190 190 0 0 0 665 623 Z",
]
func svg(_ colors: [String]) -> String {
  var s =
    "<svg xmlns='http://www.w3.org/2000/svg' width='1024' height='1024' viewBox='-10 0 1024 1024'>"
  for (i, p) in paths.enumerated() { s += "<path id='part-\(i)' d='\(p)' fill='#\(colors[i])'/>" }
  return s + "</svg>"
}
let palettes = [
  ["122942", "00A992", "0081BD", "3157BD"], ["F5FAFF", "63EDCE", "52C6F5", "8599FF"],
  ["184E4C", "184E4C", "184E4C", "184E4C"],
]
func color(_ h: Int) -> NSColor {
  NSColor(
    srgbRed: CGFloat(h >> 16) / 255, green: CGFloat(h >> 8 & 255) / 255,
    blue: CGFloat(h & 255) / 255, alpha: 1)
}
// Run from the repository root. Keep a transparent safe area around the macOS tile.
let dir = URL(fileURLWithPath: "target/mac/IconQA/Diskard.iconset", isDirectory: true)
try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
let source = svg(palettes[1])
try source.write(toFile: "design/icon/Diskard.svg", atomically: true, encoding: .utf8)
let mark = NSImage(data: Data(source.utf8))!
func draw(_ pixels: Int) -> Data {
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
    bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  let context = NSGraphicsContext(bitmapImageRep: rep)!
  NSGraphicsContext.current = context
  let scale = CGFloat(pixels) / 1024
  context.cgContext.scaleBy(x: scale, y: scale)
  let r = NSRect(x: 100, y: 100, width: 824, height: 824)
  let tile = NSBezierPath(roundedRect: r, xRadius: 191, yRadius: 191)
  NSGraphicsContext.saveGraphicsState()
  let shadow = NSShadow()
  shadow.shadowBlurRadius = 24
  shadow.shadowOffset = NSSize(width: 0, height: -14)
  shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
  shadow.set()
  color(0x14233C).setFill()
  tile.fill()
  NSGraphicsContext.restoreGraphicsState()
  NSGradient(starting: color(0x203654), ending: color(0x0C172E))!.draw(in: tile, angle: -90)
  tile.lineWidth = 3
  NSColor.white.withAlphaComponent(0.15).setStroke()
  tile.stroke()
  mark.draw(in: r)
  NSGraphicsContext.restoreGraphicsState()
  return rep.representation(using: .png, properties: [:])!
}
for size in [16, 32, 128, 256, 512] {
  for factor in [1, 2] {
    let suffix = factor == 2 ? "@2x" : ""
    let data = draw(size * factor)
    try data.write(to: dir.appendingPathComponent("icon_\(size)x\(size)\(suffix).png"))
    if size * factor == 1024 { try data.write(to: URL(fileURLWithPath: "design/icon/Diskard.png")) }
  }
}
