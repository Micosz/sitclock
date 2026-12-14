// WindowScene — วิวนอกหน้าต่างของแต่ละห้อง วาดด้วย Canvas
// ท้องฟ้าเปลี่ยนตามเวลาจริง (กลางคืน → รุ่งเช้า → กลางวัน → เย็น) และมีของขยับ เช่น เมฆ เรือ ปลา หิมะ

import SwiftUI

struct RGB {
    var r, g, b: Double
    init(_ r: Double, _ g: Double, _ b: Double) { self.r = r; self.g = g; self.b = b }
    init(hex: UInt32) { self.init(Double((hex >> 16) & 0xFF) / 255, Double((hex >> 8) & 0xFF) / 255, Double(hex & 0xFF) / 255) }
    func mix(_ o: RGB, _ f: Double) -> RGB { RGB(r + (o.r - r) * f, g + (o.g - g) * f, b + (o.b - b) * f) }
    var color: Color { Color(red: r, green: g, blue: b) }
}

/// ท้องฟ้าตามชั่วโมง (0...24)
enum Sky {
    // (ชั่วโมง, บน, ล่าง, ความมืด)
    private static let keys: [(Double, RGB, RGB, Double)] = [
        (0, RGB(0.04, 0.06, 0.15), RGB(0.11, 0.17, 0.33), 1),
        (5, RGB(0.04, 0.06, 0.15), RGB(0.11, 0.17, 0.33), 1),
        (6.3, RGB(0.45, 0.55, 0.85), RGB(0.98, 0.72, 0.60), 0.4),
        (8, RGB(0.36, 0.66, 0.95), RGB(0.80, 0.91, 1.00), 0),
        (16.5, RGB(0.36, 0.66, 0.95), RGB(0.80, 0.91, 1.00), 0),
        (18, RGB(0.36, 0.27, 0.58), RGB(0.98, 0.55, 0.36), 0.5),
        (19.5, RGB(0.04, 0.06, 0.15), RGB(0.11, 0.17, 0.33), 1),
        (24, RGB(0.04, 0.06, 0.15), RGB(0.11, 0.17, 0.33), 1),
    ]

    static func at(_ hour: Double) -> (top: RGB, bottom: RGB, night: Double) {
        let h = hour.truncatingRemainder(dividingBy: 24)
        for i in 0..<(keys.count - 1) where h >= keys[i].0 && h <= keys[i + 1].0 {
            let a = keys[i], b = keys[i + 1]
            let f = (h - a.0) / max(0.001, b.0 - a.0)
            return (a.1.mix(b.1, f), a.2.mix(b.2, f), a.3 + (b.3 - a.3) * f)
        }
        return (keys[0].1, keys[0].2, 1)
    }

    static func hour(of date: Date) -> Double {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return Double(c.hour ?? 12) + Double(c.minute ?? 0) / 60
    }
}

struct WindowScene: View {
    let viewID: String
    var date: Date = Date()
    var animated = true

    var body: some View {
        if animated {
            TimelineView(.animation(minimumInterval: 1.0 / 20)) { tl in
                canvas(t: tl.date.timeIntervalSinceReferenceDate, hour: Sky.hour(of: tl.date))
            }
        } else {
            canvas(t: 0, hour: Sky.hour(of: date))
        }
    }

    private func canvas(t: Double, hour: Double) -> some View {
        Canvas { ctx, size in
            var p = ViewPainter(ctx: ctx, w: size.width, h: size.height, t: t, hour: hour)
            p.paint(viewID)
        }
    }
}

/// สุ่มแบบคงที่ (ค่าเดิมทุกครั้งสำหรับ i เดิม)
func rnd(_ i: Int, _ salt: Int = 0) -> Double {
    let x = sin(Double(i) * 12.9898 + Double(salt) * 78.233) * 43758.5453
    return x - x.rounded(.down)
}

struct ViewPainter {
    let ctx: GraphicsContext
    let w: Double, h: Double, t: Double, hour: Double
    var night: Double = 0

    init(ctx: GraphicsContext, w: Double, h: Double, t: Double, hour: Double) {
        self.ctx = ctx; self.w = w; self.h = h; self.t = t; self.hour = hour
    }

    var rect: CGRect { CGRect(x: 0, y: 0, width: w, height: h) }

    mutating func paint(_ id: String) {
        switch id {
        case "view.underwater": underwater(); return
        case "view.space": space(); return
        case "view.aurora": sky(forceNight: true); aurora(); return
        default: break
        }
        let overcast: Double = id == "view.rainforest" ? 0.45 : id == "view.snow" ? 0.3 : 0
        sky(overcast: overcast)
        switch id {
        case "view.countryside": countryside()
        case "view.bangkok": bangkok()
        case "view.beach": beach()
        case "view.mountain": mountain()
        case "view.rainforest": rainforest()
        case "view.snow": snow()
        case "view.tokyo": tokyo()
        case "view.desert": desert()
        case "view.seoul": seoul()
        case "view.greatwall": greatWall()
        case "view.halong": halong()
        case "view.marinabay": marinaBay()
        case "view.tajmahal": tajMahal()
        case "view.paris": paris()
        case "view.venice": venice()
        case "view.barcelona": barcelona()
        case "view.neuschwanstein": neuschwanstein()
        case "view.windmills": windmills()
        case "view.santorini": santorini()
        case "view.canada": canadaLake()
        case "view.maya": mayanPyramid()
        case "view.cappadocia": cappadocia()
        case "view.sydney": sydney()
        default: city()
        }
    }

    // MARK: เครื่องมือ

    func fill(_ path: Path, _ color: Color) { ctx.fill(path, with: .color(color)) }
    func fill(_ r: CGRect, _ color: Color) { ctx.fill(Path(r), with: .color(color)) }
    func gradient(_ path: Path, _ top: Color, _ bottom: Color, from y0: Double, to y1: Double) {
        ctx.fill(path, with: .linearGradient(Gradient(colors: [top, bottom]),
                                             startPoint: CGPoint(x: 0, y: y0), endPoint: CGPoint(x: 0, y: y1)))
    }
    func emoji(_ e: String, _ x: Double, _ y: Double, _ size: Double, flip: Bool = false) {
        var c = ctx
        if flip {
            c.translateBy(x: x, y: 0); c.scaleBy(x: -1, y: 1); c.translateBy(x: -x, y: 0)
        }
        c.draw(Text(e).font(.system(size: size)), at: CGPoint(x: x, y: y), anchor: .bottom)
    }
    func ellipse(_ cx: Double, _ cy: Double, _ rw: Double, _ rh: Double) -> Path {
        Path(ellipseIn: CGRect(x: cx - rw, y: cy - rh, width: rw * 2, height: rh * 2))
    }
    /// ดีดค่าให้วนกลับมาเริ่มใหม่ (ของที่ลอยผ่านหน้าต่าง)
    func wrap(_ v: Double, _ span: Double) -> Double { let m = v.truncatingRemainder(dividingBy: span); return m < 0 ? m + span : m }
    /// เนินโค้ง
    func hills(base: Double, amp: Double, freq: Double, phase: Double, color: Color) {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: h))
        for i in 0...40 {
            let x = w * Double(i) / 40
            p.addLine(to: CGPoint(x: x, y: base - amp * (0.5 + 0.5 * sin(x / w * .pi * freq + phase))))
        }
        p.addLine(to: CGPoint(x: w, y: h)); p.closeSubpath()
        fill(p, color)
    }
    func dim(_ c: RGB) -> Color { c.mix(RGB(0.05, 0.07, 0.15), night * 0.7).color }

    // MARK: ท้องฟ้า

    mutating func sky(forceNight: Bool = false, overcast: Double = 0) {
        var s = Sky.at(forceNight ? 0 : hour)
        if overcast > 0 {
            s.top = s.top.mix(RGB(0.55, 0.6, 0.65).mix(RGB(0.1, 0.12, 0.18), s.night), overcast)
            s.bottom = s.bottom.mix(RGB(0.75, 0.78, 0.8).mix(RGB(0.15, 0.17, 0.22), s.night), overcast)
        }
        night = s.night
        gradient(Path(rect), s.top.color, s.bottom.color, from: 0, to: h * 0.8)
        // ดาว
        if night > 0.3 && overcast < 0.3 {
            for i in 0..<60 {
                let tw = 0.5 + 0.5 * sin(t * (1 + rnd(i, 3)) + Double(i))
                fill(ellipse(rnd(i, 1) * w, rnd(i, 2) * h * 0.6, 0.9, 0.9), .white.opacity((night - 0.3) * tw))
            }
        }
        // ดวงอาทิตย์ / ดวงจันทร์ โค้งข้ามฟ้า
        if !forceNight && overcast < 0.4 {
            let day = hour >= 6 && hour < 18.5
            let f = day ? (hour - 6) / 12.5 : wrap(hour - 18.5, 24) / 11.5
            let x = w * (0.1 + 0.8 * f), y = h * (0.55 - 0.42 * sin(f * .pi))
            if day {
                fill(ellipse(x, y, 34, 34), Color(red: 1, green: 0.9, blue: 0.6).opacity(0.25))
                fill(ellipse(x, y, 16, 16), Color(red: 1, green: 0.93, blue: 0.7))
            } else {
                fill(ellipse(x, y, 13, 13), Color(red: 0.97, green: 0.95, blue: 0.85))
                fill(ellipse(x + 5, y - 4, 11, 11), Sky.at(hour).top.color)
            }
        }
        // เมฆ
        if night < 0.8 {
            for i in 0..<4 {
                let x = wrap(rnd(i, 4) * w + t * (4 + 3 * rnd(i, 5)), w + 160) - 80
                let y = h * (0.12 + 0.25 * rnd(i, 6))
                let c = Color.white.opacity(0.75 * (1 - night) + overcast * 0.2)
                fill(ellipse(x, y, 30, 10), c); fill(ellipse(x + 18, y - 6, 18, 10), c); fill(ellipse(x - 14, y - 3, 14, 8), c)
            }
        }
    }

    // MARK: วิวแต่ละห้อง

    func city() {
        var x = -10.0, i = 0
        while x < w {
            let bw = w / 9 * (0.6 + 0.6 * rnd(i, 10))
            let bh = h * (0.25 + 0.5 * rnd(i, 11))
            let r = CGRect(x: x, y: h - bh, width: bw - 3, height: bh)
            fill(r, dim(RGB(0.55, 0.6, 0.7).mix(RGB(0.35, 0.4, 0.5), rnd(i, 12))))
            // หน้าต่างตึก
            let cols = max(2, Int(bw / 12)), rows = Int(bh / 14)
            for c in 0..<cols { for rr in 0..<rows {
                let lit = rnd(i * 97 + c * 13 + rr, 7) < 0.1 + 0.6 * night
                let wr = CGRect(x: x + 4 + Double(c) * (bw - 8) / Double(cols), y: h - bh + 6 + Double(rr) * 14, width: 5, height: 7)
                fill(wr, lit && night > 0.2 ? Color(red: 1, green: 0.85, blue: 0.5).opacity(0.9) : Color.white.opacity(0.18 * (1 - night)))
            } }
            x += bw; i += 1
        }
        // รถไฟฟ้า
        let tx = wrap(t * 40, w + 200) - 150
        fill(CGRect(x: 0, y: h * 0.82, width: w, height: 3), dim(RGB(0.4, 0.42, 0.48)))
        fill(Path(roundedRect: CGRect(x: tx, y: h * 0.82 - 12, width: 120, height: 12), cornerRadius: 4), dim(RGB(0.85, 0.87, 0.9)))
    }

    func countryside() {
        hills(base: h * 0.55, amp: h * 0.12, freq: 2.2, phase: 1, color: dim(RGB(0.45, 0.7, 0.45)))
        hills(base: h * 0.7, amp: h * 0.08, freq: 3, phase: 0, color: dim(RGB(0.55, 0.78, 0.4)))
        // นาข้าว
        for i in 0..<8 {
            let y = h * 0.75 + Double(i) * h * 0.035
            fill(CGRect(x: 0, y: y, width: w, height: h * 0.035), dim(i % 2 == 0 ? RGB(0.62, 0.82, 0.35) : RGB(0.55, 0.75, 0.3)))
        }
        emoji("🏡", w * 0.72, h * 0.6, h * 0.12)
        emoji("🌳", w * 0.15, h * 0.62, h * 0.16); emoji("🌳", w * 0.88, h * 0.66, h * 0.12)
        let bx = w * 0.3 + sin(t / 9) * w * 0.15
        emoji("🐃", bx, h * 0.86, h * 0.09, flip: cos(t / 9) < 0)
        if night > 0.5 { // หิ่งห้อย
            for i in 0..<12 {
                let a = 0.5 + 0.5 * sin(t * 2 + Double(i) * 1.7)
                fill(ellipse(rnd(i, 20) * w + sin(t + Double(i)) * 8, h * (0.6 + 0.3 * rnd(i, 21)), 1.6, 1.6), Color.yellow.opacity(a))
            }
        }
    }

    func bangkok() {
        // ฝั่งตรงข้าม
        for i in 0..<10 {
            let bw = w / 10, bh = h * (0.08 + 0.1 * rnd(i, 30))
            fill(CGRect(x: Double(i) * bw, y: h * 0.62 - bh, width: bw - 2, height: bh), dim(RGB(0.75, 0.68, 0.6)))
        }
        emoji("🛕", w * 0.5, h * 0.64, h * 0.3)
        // แม่น้ำ
        let river = CGRect(x: 0, y: h * 0.62, width: w, height: h * 0.38)
        gradient(Path(river), dim(RGB(0.45, 0.5, 0.45)), dim(RGB(0.3, 0.36, 0.33)), from: river.minY, to: h)
        for i in 0..<14 {
            let y = h * 0.66 + Double(i % 7) * h * 0.05
            let x = wrap(rnd(i, 31) * w + t * 10, w + 60) - 30
            fill(CGRect(x: x, y: y, width: 24, height: 1.5), Color.white.opacity(0.25))
            if night > 0.4 { fill(CGRect(x: x, y: y + 3, width: 6, height: 1.5), Color.yellow.opacity(0.5 * night)) }
        }
        emoji("🚤", wrap(t * 25, w + 120) - 60, h * 0.85, h * 0.1)
        emoji("⛴️", w - wrap(t * 9, w + 160) + 80, h * 0.75, h * 0.12, flip: true)
    }

    func beach() {
        let horizon = h * 0.55
        let sea = CGRect(x: 0, y: horizon, width: w, height: h * 0.27)
        gradient(Path(sea), dim(RGB(0.2, 0.55, 0.75)), dim(RGB(0.3, 0.75, 0.8)), from: horizon, to: sea.maxY)
        for i in 0..<5 {
            let y: Double = horizon + Double(i + 1) * Double(sea.height) / 6.0
            let shift = sin(t * 0.8 + Double(i)) * 12
            var p = Path()
            p.move(to: CGPoint(x: 0, y: y))
            for k in 0...30 { let x = w * Double(k) / 30; p.addLine(to: CGPoint(x: x, y: y + sin(x / 18 + t + Double(i)) * 1.5)) }
            ctx.stroke(p.offsetBy(dx: shift, dy: 0), with: .color(.white.opacity(0.35)), lineWidth: 1.2)
        }
        if night > 0.5 { fill(CGRect(x: w * 0.45, y: horizon + 4, width: w * 0.1, height: sea.height - 8), Color.white.opacity(0.12)) }
        fill(CGRect(x: 0, y: sea.maxY, width: w, height: h - sea.maxY), dim(RGB(0.95, 0.85, 0.65)))
        emoji("⛵", wrap(t * 6, w + 100) - 50, horizon + 14, h * 0.09)
        emoji("🌴", w * 0.08, h * 1.02, h * 0.42); emoji("🌴", w * 0.93, h * 1.02, h * 0.34, flip: true)
        emoji("🐚", w * 0.6, h * 0.95, h * 0.06)
    }

    func mountain() {
        let ranges: [(Double, RGB)] = [(0.42, RGB(0.55, 0.6, 0.75)), (0.55, RGB(0.42, 0.52, 0.62)), (0.7, RGB(0.3, 0.45, 0.4))]
        for (k, r) in ranges.enumerated() {
            var p = Path(); p.move(to: CGPoint(x: 0, y: h))
            for i in 0...8 {
                let x = w * Double(i) / 8
                let peak = i % 2 == 0 ? h * r.0 + h * 0.1 * rnd(i, 40 + k) : h * r.0 - h * 0.12 * rnd(i, 41 + k)
                p.addLine(to: CGPoint(x: x, y: peak))
            }
            p.addLine(to: CGPoint(x: w, y: h)); p.closeSubpath()
            fill(p, dim(r.1))
            // หมอก
            for i in 0..<3 {
                let x = wrap(rnd(i, 50 + k) * w + t * (2 + Double(k)), w + 200) - 100
                fill(ellipse(x, h * (r.0 + 0.12), 90, 10), Color.white.opacity(0.22 * (1 - night * 0.6)))
            }
        }
        for i in 0..<7 { emoji("🌲", w * (0.05 + 0.15 * Double(i)), h * 1.02, h * (0.16 + 0.08 * rnd(i, 55))) }
    }

    func rainforest() {
        hills(base: h * 0.6, amp: h * 0.1, freq: 4, phase: 2, color: dim(RGB(0.2, 0.42, 0.28)))
        let plants = ["🌳", "🌴", "🌿", "🌳", "🌱", "🌿"]
        for i in 0..<12 {
            emoji(plants[i % plants.count], w * (rnd(i, 60) * 1.1 - 0.05), h * (0.8 + 0.25 * rnd(i, 61)), h * (0.18 + 0.15 * rnd(i, 62)))
        }
        emoji("🦜", w * 0.7 + sin(t / 3) * 20, h * 0.4 + cos(t / 2) * 6, h * 0.07)
        rain(count: 70, color: .white.opacity(0.35))
    }

    func snow() {
        hills(base: h * 0.6, amp: h * 0.1, freq: 2, phase: 0.5, color: dim(RGB(0.88, 0.92, 0.98)))
        hills(base: h * 0.78, amp: h * 0.06, freq: 3, phase: 2, color: dim(RGB(0.95, 0.97, 1)))
        for i in 0..<6 { emoji("🌲", w * (0.06 + 0.17 * Double(i)), h * (0.78 + 0.1 * rnd(i, 70)), h * 0.2) }
        emoji("⛄", w * 0.62, h * 0.95, h * 0.14)
        flakes(count: 70, color: .white, size: 2.2, speed: 18)
    }

    func tokyo() {
        // ฟูจิ
        var fuji = Path()
        fuji.move(to: CGPoint(x: w * 0.25, y: h * 0.75)); fuji.addLine(to: CGPoint(x: w * 0.45, y: h * 0.3))
        fuji.addLine(to: CGPoint(x: w * 0.55, y: h * 0.3)); fuji.addLine(to: CGPoint(x: w * 0.78, y: h * 0.75)); fuji.closeSubpath()
        fill(fuji, dim(RGB(0.45, 0.52, 0.7)))
        var cap = Path()
        cap.move(to: CGPoint(x: w * 0.40, y: h * 0.39)); cap.addLine(to: CGPoint(x: w * 0.45, y: h * 0.3))
        cap.addLine(to: CGPoint(x: w * 0.55, y: h * 0.3)); cap.addLine(to: CGPoint(x: w * 0.61, y: h * 0.39))
        cap.addLine(to: CGPoint(x: w * 0.55, y: h * 0.37)); cap.addLine(to: CGPoint(x: w * 0.5, y: h * 0.4)); cap.addLine(to: CGPoint(x: w * 0.45, y: h * 0.37)); cap.closeSubpath()
        fill(cap, dim(RGB(0.97, 0.97, 1)))
        for i in 0..<16 {
            let bw = w / 16, bh = h * (0.1 + 0.18 * rnd(i, 80))
            fill(CGRect(x: Double(i) * bw, y: h - bh, width: bw - 2, height: bh), dim(RGB(0.7, 0.68, 0.72).mix(RGB(0.5, 0.48, 0.55), rnd(i, 81))))
            if night > 0.3 && rnd(i, 82) < 0.6 { fill(CGRect(x: Double(i) * bw + 4, y: h - bh + 5, width: bw - 10, height: 3), Color.pink.opacity(0.7)) }
        }
        emoji("🏯", w * 0.85, h * 0.92, h * 0.22)
        flakes(count: 30, color: Color(red: 1, green: 0.75, blue: 0.82), size: 2.6, speed: 12, sway: 18)
    }

    func desert() {
        hills(base: h * 0.62, amp: h * 0.1, freq: 2.5, phase: 0.3, color: dim(RGB(0.92, 0.72, 0.45)))
        hills(base: h * 0.78, amp: h * 0.08, freq: 1.6, phase: 1.8, color: dim(RGB(0.96, 0.8, 0.52)))
        fill(ellipse(w * 0.7, h * 0.86, w * 0.12, h * 0.03), dim(RGB(0.3, 0.65, 0.8)))
        emoji("🌴", w * 0.64, h * 0.86, h * 0.2); emoji("🌴", w * 0.79, h * 0.86, h * 0.16, flip: true)
        emoji("🌵", w * 0.15, h * 0.95, h * 0.15)
        emoji("🐪", w - wrap(t * 8, w + 120) + 60, h * 0.75, h * 0.1, flip: false)
    }

    func aurora() {
        for k in 0..<3 {
            var p = Path()
            let base = h * (0.2 + 0.1 * Double(k))
            p.move(to: CGPoint(x: 0, y: base))
            for i in 0...40 {
                let x = w * Double(i) / 40
                p.addLine(to: CGPoint(x: x, y: base + sin(x / w * 5 + t * 0.4 + Double(k)) * h * 0.06))
            }
            for i in stride(from: 40, through: 0, by: -1) {
                let x = w * Double(i) / 40
                p.addLine(to: CGPoint(x: x, y: base + h * 0.22 + sin(x / w * 4 + t * 0.3 + Double(k)) * h * 0.05))
            }
            p.closeSubpath()
            let c1 = k == 1 ? Color(red: 0.6, green: 0.4, blue: 0.95) : Color(red: 0.3, green: 1, blue: 0.6)
            ctx.fill(p, with: .linearGradient(Gradient(colors: [c1.opacity(0.0), c1.opacity(0.45), c1.opacity(0.0)]),
                                              startPoint: CGPoint(x: 0, y: base - h * 0.05), endPoint: CGPoint(x: 0, y: base + h * 0.3)))
        }
        hills(base: h * 0.72, amp: h * 0.15, freq: 3, phase: 0, color: RGB(0.12, 0.14, 0.22).color)
        hills(base: h * 0.86, amp: h * 0.05, freq: 2, phase: 1, color: RGB(0.75, 0.8, 0.9).color)
        emoji("🦌", w * 0.3, h * 0.93, h * 0.1)
        for i in 0..<4 { emoji("🌲", w * (0.6 + 0.1 * Double(i)), h * 0.95, h * 0.14) }
    }

    mutating func underwater() {
        night = Sky.at(hour).night
        gradient(Path(rect), RGB(0.1, 0.55, 0.75).mix(RGB(0.02, 0.1, 0.25), night).color,
                 RGB(0.02, 0.2, 0.4).mix(RGB(0.0, 0.04, 0.12), night).color, from: 0, to: h)
        // แสงส่องลงมา
        for i in 0..<5 {
            let x = w * (0.1 + 0.2 * Double(i)) + sin(t * 0.3 + Double(i)) * 20
            var p = Path()
            p.move(to: CGPoint(x: x - 10, y: 0)); p.addLine(to: CGPoint(x: x + 14, y: 0))
            p.addLine(to: CGPoint(x: x + 60, y: h)); p.addLine(to: CGPoint(x: x + 20, y: h)); p.closeSubpath()
            fill(p, Color.white.opacity(0.06 * (1 - night)))
        }
        hills(base: h * 0.9, amp: h * 0.05, freq: 3, phase: 0, color: dim(RGB(0.85, 0.78, 0.6)))
        emoji("🪸", w * 0.12, h * 0.98, h * 0.18); emoji("🪸", w * 0.82, h * 0.98, h * 0.14)
        emoji("🐚", w * 0.5, h * 0.97, h * 0.06)
        let fish = ["🐠", "🐟", "🐡", "🐠", "🐟"]
        for i in 0..<fish.count {
            let dir = i % 2 == 0
            let speed = 12 + 10 * rnd(i, 90)
            let x = dir ? wrap(rnd(i, 91) * w + t * speed, w + 80) - 40 : w - wrap(rnd(i, 91) * w + t * speed, w + 80) + 40
            emoji(fish[i], x, h * (0.25 + 0.5 * rnd(i, 92)) + sin(t + Double(i)) * 5, h * 0.08, flip: dir)
        }
        emoji("🐢", w - wrap(t * 5, w + 120) + 60, h * 0.45, h * 0.12, flip: false)
        for i in 0..<16 {
            let y = h - wrap(rnd(i, 93) * h + t * 20, h + 20)
            ctx.stroke(ellipse(rnd(i, 94) * w + sin(t + Double(i)) * 4, y, 2.5, 2.5), with: .color(.white.opacity(0.5)), lineWidth: 1)
        }
    }

    func space() {
        fill(rect, Color(red: 0.01, green: 0.01, blue: 0.05))
        for i in 0..<90 {
            let tw = 0.4 + 0.6 * abs(sin(t * (0.5 + rnd(i, 3)) + Double(i)))
            fill(ellipse(rnd(i, 1) * w, rnd(i, 2) * h, 0.8 + rnd(i, 4), 0.8 + rnd(i, 4)), .white.opacity(tw))
        }
        // โลก
        let ex = w * 0.2, ey = h * 1.05, er = h * 0.5
        fill(ellipse(ex, ey, er + 8, er + 8), Color(red: 0.4, green: 0.7, blue: 1).opacity(0.25))
        fill(ellipse(ex, ey, er, er), Color(red: 0.15, green: 0.4, blue: 0.85))
        var land = ctx
        land.clip(to: ellipse(ex, ey, er, er))
        for i in 0..<5 {
            let x = ex - er + wrap(rnd(i, 100) * er * 2 + t * 2, er * 2.4)
            land.fill(ellipse(x, ey - er * (0.2 + 0.6 * rnd(i, 101)), er * 0.22, er * 0.12), with: .color(Color(red: 0.3, green: 0.65, blue: 0.35)))
        }
        emoji("🪐", w * 0.8, h * 0.42, h * 0.2)
        emoji("🛰️", wrap(t * 15, w + 100) - 50, h * 0.25 + sin(t / 4) * 10, h * 0.08)
    }

    // MARK: ฝน หิมะ กลีบดอกไม้

    func rain(count: Int, color: Color) {
        for i in 0..<count {
            let x = rnd(i, 110) * w
            let y = wrap(rnd(i, 111) * h + t * 220, h + 20) - 10
            var p = Path(); p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x - 2, y: y + 9))
            ctx.stroke(p, with: .color(color), lineWidth: 1)
        }
    }

    func flakes(count: Int, color: Color, size: Double, speed: Double, sway: Double = 8) {
        for i in 0..<count {
            let y = wrap(rnd(i, 120) * h + t * speed * (0.6 + rnd(i, 121)), h + 10) - 5
            let x = rnd(i, 122) * w + sin(t * 0.8 + Double(i)) * sway
            fill(ellipse(x, y, size, size * 0.8), color.opacity(0.85))
        }
    }
}
