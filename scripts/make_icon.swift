// วาดไอคอน SitClock ขนาด 1024x1024: วงแหวนเวลานั่ง + คนกำลังเดิน
// รันผ่าน scripts/make_icon.sh
import Cocoa

let size: CGFloat = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

// พื้นหลังสี่เหลี่ยมมุมมนตามกริดไอคอน macOS (824/1024)
let inset: CGFloat = 100
let rect = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let squircle = NSBezierPath(roundedRect: rect, xRadius: 186, yRadius: 186)

NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
shadow.shadowBlurRadius = 28
shadow.shadowOffset = NSSize(width: 0, height: -12)
shadow.set()
rgb(0x0B1020).setFill()
squircle.fill()
NSGraphicsContext.restoreGraphicsState()

NSGradient(colors: [rgb(0x232E57), rgb(0x0B1020)])!.draw(in: squircle, angle: -90)

// แสงฟุ้งสีมิ้นต์ตรงกลาง
NSGraphicsContext.saveGraphicsState()
squircle.addClip()
NSGradient(colors: [rgb(0x5EEAD4, 0.28), rgb(0x5EEAD4, 0)])!
    .draw(fromCenter: NSPoint(x: 512, y: 470), radius: 0, toCenter: NSPoint(x: 512, y: 470), radius: 420, options: [])
NSGraphicsContext.restoreGraphicsState()

let center = NSPoint(x: 512, y: 512)
let radius: CGFloat = 270
let lineWidth: CGFloat = 46

// รางวงแหวน
let track = NSBezierPath()
track.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 360)
track.lineWidth = lineWidth
rgb(0xFFFFFF, 0.10).setStroke()
track.stroke()

// วงแหวนความคืบหน้า (ตามเข็มนาฬิกาจากด้านบน ~78%)
let endAngle: CGFloat = 90 - 360 * 0.78
let arc = NSBezierPath()
arc.appendArc(withCenter: center, radius: radius, startAngle: 90, endAngle: endAngle, clockwise: true)
arc.lineWidth = lineWidth
arc.lineCapStyle = .round
NSGraphicsContext.saveGraphicsState()
let glow = NSShadow()
glow.shadowColor = rgb(0x5EEAD4, 0.7)
glow.shadowBlurRadius = 30
glow.set()
rgb(0x5EEAD4).setStroke()
arc.stroke()
NSGraphicsContext.restoreGraphicsState()

// จุดสีอุ่นที่ปลายวงแหวน (สื่อว่าใกล้ถึงเวลาลุก)
let rad = endAngle * .pi / 180
let dot = NSPoint(x: center.x + radius * cos(rad), y: center.y + radius * sin(rad))
rgb(0xFBBF24).setFill()
NSBezierPath(ovalIn: NSRect(x: dot.x - 30, y: dot.y - 30, width: 60, height: 60)).fill()

// คนกำลังเดิน (SF Symbol) ตรงกลาง
let config = NSImage.SymbolConfiguration(pointSize: 250, weight: .semibold)
    .applying(.init(paletteColors: [rgb(0xEEF1FF)]))
if let walker = NSImage(systemSymbolName: "figure.walk", accessibilityDescription: nil)?
    .withSymbolConfiguration(config) {
    let s = walker.size
    walker.draw(in: NSRect(x: center.x - s.width / 2, y: center.y - s.height / 2, width: s.width, height: s.height))
}

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
