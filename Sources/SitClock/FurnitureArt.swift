// FurnitureArt — เฟอร์นิเจอร์วาดเองแบบแฟลต (เฟอร์นิเจอร์ใหญ่ โต๊ะกลาง ชั้นวาง)
// วาดด้วยสัดส่วนของกรอบ (0–1) จึงย่อขยายตามขนาดหน้าต่าง ฐานของทุกชิ้นอยู่ขอบล่างกรอบ

import SwiftUI

struct FurnitureArt: View {
    let design: String
    /// ของชิ้นเล็กที่วางบนโต๊ะ/ชั้น (อีโมจิ)
    var topper: String? = nil

    var body: some View {
        Canvas { ctx, size in
            var d = Draw(ctx: ctx, w: size.width, h: size.height)
            d.paint(design, topper: topper)
        }
        .shadow(color: .black.opacity(0.18), radius: 3, y: 3)
    }
}

/// สีเฟอร์นิเจอร์
private enum Wood {
    static let light = Color(red: 0.82, green: 0.64, blue: 0.44)
    static let mid = Color(red: 0.62, green: 0.43, blue: 0.27)
    static let dark = Color(red: 0.42, green: 0.28, blue: 0.18)
    static let white = Color(red: 0.96, green: 0.95, blue: 0.92)
    static let metal = Color(red: 0.25, green: 0.25, blue: 0.28)
    static let gold = Color(red: 0.85, green: 0.68, blue: 0.3)
}

private struct Draw {
    let ctx: GraphicsContext
    let w: CGFloat, h: CGFloat

    // MARK: ตัวช่วย (หน่วยเป็นสัดส่วนของกรอบ)

    func R(_ x: CGFloat, _ y: CGFloat, _ rw: CGFloat, _ rh: CGFloat) -> CGRect {
        CGRect(x: x * w, y: y * h, width: rw * w, height: rh * h)
    }
    func box(_ x: CGFloat, _ y: CGFloat, _ rw: CGFloat, _ rh: CGFloat, _ c: Color, r: CGFloat = 0.02) {
        ctx.fill(Path(roundedRect: R(x, y, rw, rh), cornerRadius: r * min(w, h) * 4), with: .color(c))
    }
    func oval(_ x: CGFloat, _ y: CGFloat, _ rw: CGFloat, _ rh: CGFloat, _ c: Color) {
        ctx.fill(Path(ellipseIn: R(x, y, rw, rh)), with: .color(c))
    }
    func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ c: Color, _ lw: CGFloat = 1.5) {
        var p = Path()
        p.move(to: CGPoint(x: x1 * w, y: y1 * h)); p.addLine(to: CGPoint(x: x2 * w, y: y2 * h))
        ctx.stroke(p, with: .color(c), lineWidth: lw)
    }
    func emoji(_ s: String, _ x: CGFloat, _ y: CGFloat, size: CGFloat) {
        ctx.draw(Text(s).font(.system(size: size)), at: CGPoint(x: x * w, y: y * h), anchor: .bottom)
    }
    func legs(_ x: CGFloat, _ rw: CGFloat, top: CGFloat, _ c: Color, width lw: CGFloat = 0.035) {
        box(x, top, lw, 1 - top, c, r: 0.003)
        box(x + rw - lw, top, lw, 1 - top, c, r: 0.003)
    }
    /// สันหนังสือหลากสีในช่อง
    func books(_ x: CGFloat, _ y: CGFloat, _ rw: CGFloat, _ rh: CGFloat, seed: Int) {
        let colors: [Color] = [Color(red: 0.8, green: 0.3, blue: 0.3), Color(red: 0.3, green: 0.5, blue: 0.75),
                               Color(red: 0.95, green: 0.75, blue: 0.3), Color(red: 0.35, green: 0.62, blue: 0.45),
                               Color(red: 0.6, green: 0.45, blue: 0.7), Color(red: 0.92, green: 0.9, blue: 0.85)]
        var bx = x
        var i = seed
        while bx < x + rw * 0.85 {
            let bw = rw * (0.07 + 0.04 * CGFloat(i % 3))
            let bh = rh * (0.7 + 0.1 * CGFloat(i % 4))
            box(bx, y + rh - bh, bw, bh, colors[i % colors.count], r: 0.002)
            bx += bw + rw * 0.01
            i += 1
        }
    }

    // MARK: แบบต่างๆ

    mutating func paint(_ design: String, topper: String?) {
        switch design {
        // เฟอร์นิเจอร์ใหญ่
        case "sofa": sofa(Color(red: 0.42, green: 0.6, blue: 0.85), wide: true)
        case "armchair": sofa(Color(red: 0.88, green: 0.68, blue: 0.3), wide: false)
        case "beanbag": beanbag()
        case "bed": bed()
        case "bookcase": bookcase()
        case "piano": piano()
        case "desk": desk()
        case "dresser": dresser()
        case "wardrobe": wardrobe()
        case "tvstand": tvstand()
        // โต๊ะกลาง
        case "wood", "round", "glass", "kotatsu", "marble": table(design, topper)
        // ชั้นวาง
        case "plank", "floating", "double", "cubby": shelf(design, topper)
        default: break
        }
    }

    func sofa(_ c: Color, wide: Bool) {
        let dark = c.opacity(0.75)
        let x0: CGFloat = wide ? 0.02 : 0.18, sw: CGFloat = wide ? 0.96 : 0.64
        box(x0 + 0.06, 0.32, sw - 0.12, 0.38, c, r: 0.03)                   // พนักพิง
        box(x0, 0.58, sw, 0.3, c, r: 0.025)                                // เบาะ
        box(x0, 0.45, 0.1, 0.43, dark, r: 0.025)                           // ที่วางแขน
        box(x0 + sw - 0.1, 0.45, 0.1, 0.43, dark, r: 0.025)
        let n = wide ? 2 : 1
        for i in 0..<n {                                                   // หมอนอิง
            let cw = (sw - 0.24) / CGFloat(n)
            box(x0 + 0.12 + CGFloat(i) * cw, 0.4, cw - 0.02, 0.2, Color.white.opacity(0.35), r: 0.03)
        }
        line(x0 + 0.1, 0.66, x0 + sw - 0.1, 0.66, .black.opacity(0.12), 1)
        legs(x0 + 0.04, sw - 0.08, top: 0.88, Wood.dark, width: 0.04)
    }

    func beanbag() {
        var p = Path()
        p.move(to: CGPoint(x: 0.18 * w, y: 0.98 * h))
        p.addCurve(to: CGPoint(x: 0.5 * w, y: 0.42 * h), control1: CGPoint(x: 0.05 * w, y: 0.7 * h), control2: CGPoint(x: 0.25 * w, y: 0.42 * h))
        p.addCurve(to: CGPoint(x: 0.84 * w, y: 0.98 * h), control1: CGPoint(x: 0.78 * w, y: 0.42 * h), control2: CGPoint(x: 0.98 * w, y: 0.72 * h))
        p.closeSubpath()
        ctx.fill(p, with: .color(Color(red: 0.93, green: 0.5, blue: 0.45)))
        oval(0.34, 0.6, 0.34, 0.16, .black.opacity(0.1))                     // รอยยุบที่นั่ง
        line(0.5, 0.45, 0.46, 0.95, .white.opacity(0.25), 2)
    }

    func bed() {
        box(0.02, 0.28, 0.08, 0.7, Wood.mid, r: 0.02)                       // หัวเตียง
        box(0.04, 0.62, 0.94, 0.22, Wood.mid, r: 0.01)                      // โครง
        box(0.06, 0.5, 0.9, 0.16, Wood.white, r: 0.02)                      // ที่นอน
        box(0.11, 0.42, 0.22, 0.13, Color.white, r: 0.03)                   // หมอน
        box(0.38, 0.47, 0.6, 0.27, Color(red: 0.55, green: 0.7, blue: 0.62), r: 0.02) // ผ้าห่ม
        for i in 0..<4 { line(0.42 + CGFloat(i) * 0.14, 0.5, 0.42 + CGFloat(i) * 0.14, 0.72, .white.opacity(0.3), 1) }
        legs(0.06, 0.9, top: 0.84, Wood.dark, width: 0.04)
    }

    func bookcase() {
        box(0.12, 0.02, 0.76, 0.96, Wood.mid, r: 0.01)
        let inner: (CGFloat, CGFloat) = (0.17, 0.66)
        for i in 0..<4 {
            let y = 0.06 + CGFloat(i) * 0.23
            box(inner.0, y, inner.1, 0.19, Wood.dark.opacity(0.55), r: 0.003)
            if i == 2 { oval(0.6, y + 0.08, 0.12, 0.11, Color(red: 0.4, green: 0.65, blue: 0.4)); books(inner.0 + 0.02, y + 0.02, 0.4, 0.17, seed: i) }
            else { books(inner.0 + 0.02, y + 0.02, inner.1 - 0.02, 0.17, seed: i * 3) }
        }
    }

    func piano() {
        let body = Color(red: 0.15, green: 0.12, blue: 0.12)
        box(0.08, 0.15, 0.84, 0.55, body, r: 0.015)                          // ตัวเปียโน
        box(0.3, 0.22, 0.4, 0.12, Wood.white.opacity(0.9), r: 0.005)         // ที่วางโน้ต
        line(0.36, 0.26, 0.64, 0.26, .black.opacity(0.4), 1); line(0.36, 0.3, 0.6, 0.3, .black.opacity(0.4), 1)
        box(0.04, 0.58, 0.92, 0.1, Color.white, r: 0.004)                    // คีย์ขาว
        for i in 0..<14 {
            let x = 0.06 + CGFloat(i) * 0.064
            if i % 7 != 2 && i % 7 != 6 { box(x + 0.04, 0.58, 0.028, 0.06, .black, r: 0.002) }
            line(x, 0.58, x, 0.68, .black.opacity(0.15), 0.8)
        }
        box(0.04, 0.68, 0.92, 0.05, body, r: 0.004)
        legs(0.1, 0.8, top: 0.73, body, width: 0.05)
        box(0.38, 0.84, 0.24, 0.05, body, r: 0.01)                           // เก้าอี้
        legs(0.4, 0.2, top: 0.89, Wood.dark, width: 0.025)
    }

    func desk() {
        box(0.02, 0.5, 0.96, 0.07, Wood.light, r: 0.006)                     // ท็อปโต๊ะ
        box(0.66, 0.57, 0.28, 0.41, Wood.mid, r: 0.006)                      // ตู้ลิ้นชัก
        for i in 0..<3 {
            line(0.66, 0.7 + CGFloat(i) * 0.13, 0.94, 0.7 + CGFloat(i) * 0.13, .black.opacity(0.18), 1)
            box(0.78, 0.62 + CGFloat(i) * 0.13, 0.05, 0.02, Wood.dark, r: 0.003)
        }
        box(0.05, 0.57, 0.035, 0.41, Wood.mid, r: 0.003)
        // แล็ปท็อป
        box(0.22, 0.26, 0.34, 0.22, Color(red: 0.75, green: 0.77, blue: 0.8), r: 0.008)
        box(0.24, 0.28, 0.3, 0.18, Color(red: 0.3, green: 0.55, blue: 0.8), r: 0.004)
        box(0.18, 0.47, 0.42, 0.03, Color(red: 0.7, green: 0.72, blue: 0.75), r: 0.006)
        // โคมโต๊ะ
        line(0.8, 0.5, 0.8, 0.26, Wood.metal, 2); line(0.8, 0.26, 0.7, 0.2, Wood.metal, 2)
        oval(0.62, 0.15, 0.14, 0.1, Wood.gold)
    }

    func dresser() {
        box(0.12, 0.3, 0.76, 0.6, Wood.light, r: 0.01)
        for i in 0..<3 {
            let y = 0.34 + CGFloat(i) * 0.185
            box(0.16, y, 0.68, 0.16, Wood.mid.opacity(0.35), r: 0.005)
            oval(0.47, y + 0.06, 0.06, 0.04, Wood.dark)
        }
        legs(0.15, 0.7, top: 0.9, Wood.dark, width: 0.04)
        // ของบนตู้: แจกันกับกรอบรูป
        box(0.24, 0.12, 0.13, 0.18, Wood.white, r: 0.01); box(0.26, 0.14, 0.09, 0.14, Color(red: 0.6, green: 0.78, blue: 0.9), r: 0.004)
        oval(0.6, 0.18, 0.12, 0.12, Color(red: 0.4, green: 0.55, blue: 0.75))
        oval(0.58, 0.06, 0.16, 0.14, Color(red: 0.95, green: 0.6, blue: 0.65))
    }

    func wardrobe() {
        box(0.12, 0.0, 0.76, 0.06, Wood.dark, r: 0.005)                      // บัวบน
        box(0.14, 0.05, 0.72, 0.88, Wood.mid, r: 0.01)
        line(0.5, 0.07, 0.5, 0.91, .black.opacity(0.3), 1.5)
        for x: CGFloat in [0.18, 0.54] { box(x, 0.1, 0.28, 0.78, Wood.light.opacity(0.35), r: 0.006) }
        box(0.45, 0.42, 0.02, 0.1, Wood.gold, r: 0.004); box(0.53, 0.42, 0.02, 0.1, Wood.gold, r: 0.004)
        legs(0.16, 0.68, top: 0.93, Wood.dark, width: 0.05)
    }

    func tvstand() {
        box(0.04, 0.68, 0.92, 0.24, Wood.light, r: 0.01)                     // ชั้นวาง
        line(0.36, 0.7, 0.36, 0.9, .black.opacity(0.2), 1); line(0.64, 0.7, 0.64, 0.9, .black.opacity(0.2), 1)
        box(0.42, 0.74, 0.16, 0.1, Wood.dark.opacity(0.5), r: 0.004)
        legs(0.07, 0.86, top: 0.92, Wood.dark, width: 0.04)
        box(0.46, 0.58, 0.08, 0.1, Wood.metal, r: 0.003)                    // ขาทีวี
        box(0.12, 0.14, 0.76, 0.46, Color(red: 0.1, green: 0.1, blue: 0.12), r: 0.01)
        ctx.fill(Path(roundedRect: R(0.14, 0.17, 0.72, 0.4), cornerRadius: 3),
                 with: .linearGradient(Gradient(colors: [Color(red: 0.3, green: 0.55, blue: 0.85), Color(red: 0.55, green: 0.4, blue: 0.75)]),
                                       startPoint: CGPoint(x: 0.14 * w, y: 0.17 * h), endPoint: CGPoint(x: 0.86 * w, y: 0.57 * h)))
        oval(0.62, 0.22, 0.1, 0.14, Color.white.opacity(0.5))
    }

    func table(_ design: String, _ topper: String?) {
        var topY: CGFloat = 0.52
        switch design {
        case "round":
            oval(0.12, 0.5, 0.76, 0.16, Wood.white)
            box(0.46, 0.6, 0.08, 0.32, Wood.white.opacity(0.9), r: 0.004)
            oval(0.3, 0.9, 0.4, 0.08, Wood.white)
            topY = 0.56
        case "glass":
            box(0.1, 0.65, 0.03, 0.35, Wood.metal, r: 0.003); box(0.87, 0.65, 0.03, 0.35, Wood.metal, r: 0.003)
            line(0.13, 0.9, 0.87, 0.9, Wood.metal, 2)
            box(0.04, 0.56, 0.92, 0.09, Color(red: 0.7, green: 0.88, blue: 0.95).opacity(0.75), r: 0.006)
            line(0.06, 0.58, 0.94, 0.58, .white.opacity(0.8), 1)
            topY = 0.58
        case "kotatsu":
            box(0.04, 0.46, 0.92, 0.09, Wood.light, r: 0.006)
            box(0.02, 0.55, 0.96, 0.43, Color(red: 0.8, green: 0.35, blue: 0.35), r: 0.02) // ผ้านวม
            for i in 0..<6 { oval(0.08 + CGFloat(i) * 0.15, 0.7, 0.08, 0.14, Color.white.opacity(0.35)) }
            topY = 0.48
        case "marble":
            box(0.14, 0.64, 0.025, 0.36, Wood.gold, r: 0.003); box(0.835, 0.64, 0.025, 0.36, Wood.gold, r: 0.003)
            box(0.06, 0.52, 0.88, 0.13, Wood.white, r: 0.01)
            line(0.15, 0.55, 0.35, 0.62, .gray.opacity(0.4), 0.8); line(0.6, 0.53, 0.8, 0.63, .gray.opacity(0.35), 0.8)
            topY = 0.54
        default: // wood
            box(0.0, 0.52, 1, 0.12, Wood.mid, r: 0.008)
            box(0.07, 0.64, 0.86, 0.06, Wood.dark.opacity(0.6), r: 0.003)
            legs(0.07, 0.86, top: 0.64, Wood.mid.opacity(0.9), width: 0.06)
            topY = 0.54
        }
        if let topper { emoji(topper, 0.5, topY + 0.02, size: h * 0.42) }
    }

    func shelf(_ design: String, _ topper: String?) {
        let size = h * 0.55
        switch design {
        case "floating":
            box(0.04, 0.82, 0.92, 0.15, Wood.white, r: 0.01)
            line(0.06, 0.97, 0.94, 0.97, .black.opacity(0.15), 1)
            if let topper { emoji(topper, 0.28, 0.84, size: size); emoji(topper, 0.68, 0.84, size: size * 0.8) }
            books(0.44, 0.48, 0.16, 0.34, seed: 2)
        case "double":
            for y: CGFloat in [0.5, 0.9] { box(0.02, y, 0.96, 0.08, Wood.mid, r: 0.006) }
            box(0.02, 0.06, 0.04, 0.92, Wood.dark, r: 0.004); box(0.94, 0.06, 0.04, 0.92, Wood.dark, r: 0.004)
            if let topper { emoji(topper, 0.3, 0.52, size: h * 0.38); emoji(topper, 0.7, 0.92, size: h * 0.32) }
            books(0.48, 0.18, 0.4, 0.32, seed: 1)
            books(0.1, 0.6, 0.4, 0.3, seed: 4)
        case "cubby":
            box(0.02, 0.1, 0.96, 0.88, Wood.light, r: 0.01)
            for i in 0..<3 { box(0.06 + CGFloat(i) * 0.31, 0.16, 0.27, 0.76, Wood.dark.opacity(0.45), r: 0.004) }
            if let topper { emoji(topper, 0.195, 0.9, size: h * 0.5) }
            books(0.39, 0.3, 0.27, 0.62, seed: 0)
            oval(0.76, 0.48, 0.16, 0.44, Color(red: 0.4, green: 0.65, blue: 0.45))
        default: // plank
            box(0.0, 0.82, 1, 0.14, Wood.mid, r: 0.006)
            for x: CGFloat in [0.12, 0.84] {                                 // ฉากยึด
                var p = Path()
                p.move(to: CGPoint(x: x * w, y: 0.96 * h)); p.addLine(to: CGPoint(x: x * w, y: 1.0 * h))
                p.addLine(to: CGPoint(x: (x + 0.04) * w, y: 0.96 * h))
                ctx.fill(p, with: .color(Wood.metal))
            }
            if let topper { emoji(topper, 0.3, 0.84, size: size); emoji(topper, 0.72, 0.84, size: size * 0.8) }
        }
    }
}
