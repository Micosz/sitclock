// CountryViews — วิวนอกหน้าต่างของประเทศใหม่ 15 ประเทศ วาดเป็นภาพเงาด้วย Canvas
// ใช้ท้องฟ้า กลางวัน/กลางคืน (dim) และเวลา t จาก ViewPainter ทุกวิวมีของขยับอย่างน้อย 1 อย่าง

import SwiftUI

extension ViewPainter {
    // MARK: ตัวช่วย

    /// รูปหลายเหลี่ยม จุดเป็นสัดส่วนของหน้าต่าง (0–1)
    func poly(_ pts: [(Double, Double)], _ color: Color) {
        var p = Path()
        p.move(to: CGPoint(x: pts[0].0 * w, y: pts[0].1 * h))
        for q in pts.dropFirst() { p.addLine(to: CGPoint(x: q.0 * w, y: q.1 * h)) }
        p.closeSubpath()
        fill(p, color)
    }
    func box(_ x: Double, _ y: Double, _ bw: Double, _ bh: Double, _ color: Color) {
        fill(CGRect(x: x * w, y: y * h, width: bw * w, height: bh * h), color)
    }
    /// น้ำ: ไล่สี + คลื่นเล็กๆ ที่ขยับ
    func water(from top: Double, _ a: RGB, _ b: RGB) {
        let r = CGRect(x: 0, y: top * h, width: w, height: h - top * h)
        gradient(Path(r), dim(a), dim(b), from: r.minY, to: h)
        for i in 0..<12 {
            let y = r.minY + 6 + Double(i % 6) * (r.height - 8) / 6
            let x = wrap(rnd(i, 300) * w + t * 8, w + 60) - 30
            fill(CGRect(x: x, y: y, width: 18 + 10 * rnd(i, 301), height: 1.4), Color.white.opacity(0.28))
        }
    }
    /// นกบินเป็นรูปตัว V
    func birds(_ n: Int, y: Double, speed: Double = 14) {
        for i in 0..<n {
            let x = wrap(rnd(i, 310) * w + t * speed, w + 80) - 40
            let yy = h * y + Double(i % 3) * 7 + sin(t * 2 + Double(i)) * 2
            let flap = 3 + 2 * sin(t * 6 + Double(i))
            var p = Path()
            p.move(to: CGPoint(x: x - 5, y: yy - flap)); p.addLine(to: CGPoint(x: x, y: yy)); p.addLine(to: CGPoint(x: x + 5, y: yy - flap))
            ctx.stroke(p, with: .color(dim(RGB(0.2, 0.2, 0.25)).opacity(1 - night * 0.6)), lineWidth: 1.3)
        }
    }
    /// แสงไฟหน้าต่างตอนกลางคืน (ช่องเล็กๆ บนตึก)
    func lit(_ x: Double, _ y: Double, _ bw: Double, _ bh: Double, seed: Int, warm: Bool = true) {
        guard night > 0.2 else { return }
        let c = warm ? Color(red: 1, green: 0.85, blue: 0.5) : Color(red: 0.75, green: 0.9, blue: 1)
        let cols = max(1, Int(bw * w / 9)), rows = max(1, Int(bh * h / 11))
        for cI in 0..<cols { for r in 0..<rows where rnd(seed * 31 + cI * 7 + r, 320) < 0.55 {
            fill(CGRect(x: x * w + 3 + Double(cI) * (bw * w - 4) / Double(cols), y: y * h + 3 + Double(r) * (bh * h - 4) / Double(rows),
                        width: 3, height: 4), c.opacity(0.85 * night))
        } }
    }

    // MARK: เอเชีย

    /// โซล: หอคอยนัมซานบนเนินเขา กระเช้าขึ้นลง เมืองด้านล่าง
    func seoul() {
        hills(base: h * 0.58, amp: h * 0.14, freq: 1.4, phase: 2.6, color: dim(RGB(0.38, 0.55, 0.45)))
        let tx = 0.5
        box(tx - 0.008, 0.2, 0.016, 0.3, dim(RGB(0.92, 0.92, 0.94)))
        fill(ellipse(tx * w, h * 0.25, w * 0.035, h * 0.03), dim(RGB(0.85, 0.85, 0.9)))
        box(tx - 0.03, 0.27, 0.06, 0.03, dim(RGB(0.7, 0.72, 0.78)))
        box(tx - 0.002, 0.08, 0.004, 0.12, dim(RGB(0.9, 0.3, 0.3)))
        if night > 0.3 {
            let glow = 0.5 + 0.5 * sin(t * 1.5)
            fill(ellipse(tx * w, h * 0.25, w * 0.06, h * 0.05), Color(red: 0.6, green: 0.7, blue: 1).opacity(0.25 * night * glow))
        }
        // กระเช้า
        var cable = Path()
        cable.move(to: CGPoint(x: w * 0.15, y: h * 0.7)); cable.addLine(to: CGPoint(x: w * 0.46, y: h * 0.42))
        ctx.stroke(cable, with: .color(dim(RGB(0.25, 0.25, 0.3))), lineWidth: 1)
        let f = 0.5 + 0.5 * sin(t / 6)
        let cx = w * (0.15 + 0.31 * f), cy = h * (0.7 - 0.28 * f)
        fill(Path(roundedRect: CGRect(x: cx - 6, y: cy + 2, width: 12, height: 9), cornerRadius: 2), dim(RGB(0.95, 0.75, 0.2)))
        for i in 0..<12 {
            let bw = 1.0 / 12, bh = 0.12 + 0.14 * rnd(i, 330)
            box(Double(i) * bw, 1 - bh, bw - 0.006, bh, dim(RGB(0.68, 0.7, 0.75).mix(RGB(0.5, 0.52, 0.6), rnd(i, 331))))
            lit(Double(i) * bw, 1 - bh, bw - 0.01, bh, seed: i)
        }
    }

    /// กำแพงเมืองจีน: สันเขาซ้อนกัน กำแพงคดเคี้ยวพร้อมหอสังเกตการณ์ นกบิน
    func greatWall() {
        hills(base: h * 0.5, amp: h * 0.14, freq: 2.4, phase: 0.6, color: dim(RGB(0.55, 0.62, 0.7)))
        hills(base: h * 0.72, amp: h * 0.22, freq: 1.7, phase: 1.9, color: dim(RGB(0.38, 0.52, 0.38)))
        func ridge(_ x: Double) -> Double { h * 0.72 - h * 0.22 * (0.5 + 0.5 * sin(x / w * .pi * 1.7 + 1.9)) }
        var wall = Path()
        wall.move(to: CGPoint(x: 0, y: ridge(0)))
        for i in 1...60 { let x = w * Double(i) / 60; wall.addLine(to: CGPoint(x: x, y: ridge(x))) }
        ctx.stroke(wall, with: .color(dim(RGB(0.78, 0.7, 0.58))), style: StrokeStyle(lineWidth: max(5, h * 0.025), lineCap: .round))
        ctx.stroke(wall.offsetBy(dx: 0, dy: -max(3, h * 0.014)), with: .color(dim(RGB(0.62, 0.55, 0.45))),
                   style: StrokeStyle(lineWidth: 2, dash: [3, 3]))
        for x in [0.12, 0.4, 0.68, 0.92] {
            let y = ridge(w * x)
            fill(CGRect(x: w * x - 9, y: y - 20, width: 18, height: 20), dim(RGB(0.72, 0.64, 0.52)))
            fill(CGRect(x: w * x - 11, y: y - 23, width: 22, height: 4), dim(RGB(0.6, 0.52, 0.42)))
        }
        hills(base: h * 0.95, amp: h * 0.08, freq: 3, phase: 0.2, color: dim(RGB(0.25, 0.4, 0.28)))
        birds(5, y: 0.3)
    }

    /// อ่าวฮาลอง: เขาหินปูนโผล่จากน้ำ เรือสำเภาใบแดงแล่นผ่าน
    func halong() {
        water(from: 0.62, RGB(0.35, 0.6, 0.6), RGB(0.2, 0.42, 0.45))
        let karsts: [(Double, Double, Double)] = [(0.1, 0.3, 0.12), (0.28, 0.42, 0.09), (0.48, 0.25, 0.14), (0.7, 0.38, 0.1), (0.88, 0.3, 0.12)]
        for (k, kr) in karsts.enumerated() {
            let (x, top, rw) = kr
            var p = Path()
            p.move(to: CGPoint(x: (x - rw / 2) * w, y: h * 0.64))
            p.addCurve(to: CGPoint(x: x * w, y: top * h), control1: CGPoint(x: (x - rw / 2) * w, y: h * 0.4), control2: CGPoint(x: (x - rw / 3) * w, y: top * h))
            p.addCurve(to: CGPoint(x: (x + rw / 2) * w, y: h * 0.64), control1: CGPoint(x: (x + rw / 3) * w, y: top * h), control2: CGPoint(x: (x + rw / 2) * w, y: h * 0.45))
            p.closeSubpath()
            fill(p, dim(RGB(0.4, 0.55, 0.45).mix(RGB(0.55, 0.65, 0.6), Double(k % 2) * 0.5)))
            fill(ellipse(x * w, h * 0.66, rw * w * 0.5, h * 0.015), Color.black.opacity(0.12))
        }
        // เรือสำเภา
        let bx = wrap(t * 7 + w * 0.62, w + 120) - 60, by = h * 0.8
        var hull = Path()
        hull.move(to: CGPoint(x: bx - 22, y: by)); hull.addLine(to: CGPoint(x: bx + 22, y: by))
        hull.addLine(to: CGPoint(x: bx + 16, y: by + 8)); hull.addLine(to: CGPoint(x: bx - 16, y: by + 8)); hull.closeSubpath()
        fill(hull, dim(RGB(0.4, 0.25, 0.15)))
        for dx in [-10.0, 6.0] {
            var sail = Path()
            sail.move(to: CGPoint(x: bx + dx, y: by - 30)); sail.addQuadCurve(to: CGPoint(x: bx + dx, y: by - 2), control: CGPoint(x: bx + dx + 14, y: by - 16))
            sail.addLine(to: CGPoint(x: bx + dx - 8, y: by - 2)); sail.closeSubpath()
            fill(sail, dim(RGB(0.85, 0.35, 0.25)))
        }
        if night > 0.4 { fill(ellipse(bx, by - 4, 3, 3), Color.yellow.opacity(night)) }
    }

    /// มารีนาเบย์: ตึกสามหลังมีหลังคาเรือ ซูเปอร์ทรี แสงไฟกลางคืน เรือแล่น
    func marinaBay() {
        for i in 0..<14 {
            let bw = 1.0 / 14, bh = 0.2 + 0.28 * rnd(i, 340)
            box(Double(i) * bw, 0.66 - bh, bw - 0.005, bh, dim(RGB(0.6, 0.66, 0.74).mix(RGB(0.45, 0.5, 0.6), rnd(i, 341))))
            lit(Double(i) * bw, 0.66 - bh, bw - 0.01, bh, seed: i + 40, warm: false)
        }
        for k in 0..<3 {
            let x = 0.32 + Double(k) * 0.12
            poly([(x, 0.66), (x + 0.012, 0.26), (x + 0.06, 0.26), (x + 0.07, 0.66)], dim(RGB(0.82, 0.84, 0.88)))
            lit(x + 0.012, 0.28, 0.05, 0.36, seed: 90 + k, warm: true)
        }
        poly([(0.28, 0.25), (0.68, 0.22), (0.7, 0.24), (0.3, 0.27)], dim(RGB(0.72, 0.75, 0.8)))
        // ซูเปอร์ทรี
        for (x, s) in [(0.08, 1.0), (0.17, 0.8), (0.86, 0.9)] {
            box(x - 0.006, 0.66 - 0.2 * s, 0.012, 0.2 * s, dim(RGB(0.35, 0.3, 0.4)))
            var cup = Path()
            cup.move(to: CGPoint(x: (x - 0.04 * s) * w, y: h * (0.66 - 0.24 * s)))
            cup.addLine(to: CGPoint(x: (x + 0.04 * s) * w, y: h * (0.66 - 0.24 * s)))
            cup.addLine(to: CGPoint(x: x * w, y: h * (0.66 - 0.18 * s))); cup.closeSubpath()
            fill(cup, night > 0.3 ? Color(red: 0.7, green: 0.4, blue: 0.9).opacity(0.6 + 0.4 * sin(t * 2 + x * 10)) : dim(RGB(0.4, 0.55, 0.4)))
        }
        water(from: 0.66, RGB(0.25, 0.45, 0.6), RGB(0.15, 0.3, 0.42))
        if night > 0.3 {
            for i in 0..<3 {
                let a = sin(t * 0.7 + Double(i) * 2) * 0.35
                var beam = Path()
                beam.move(to: CGPoint(x: w * 0.5, y: h * 0.25))
                beam.addLine(to: CGPoint(x: w * (0.5 + sin(a) * 0.9) - 10, y: 0)); beam.addLine(to: CGPoint(x: w * (0.5 + sin(a) * 0.9) + 10, y: 0))
                beam.closeSubpath()
                fill(beam, Color(red: 0.8, green: 0.9, blue: 1).opacity(0.12 * night))
            }
        }
        emoji("🛥️", wrap(t * 18 + w * 0.3, w + 100) - 50, h * 0.86, h * 0.08)
    }

    /// ทัชมาฮาล: โดมหัวหอม หอคอยสี่มุม สระน้ำสะท้อนเงา
    func tajMahal() {
        let marble = dim(RGB(0.97, 0.95, 0.92)), shade = dim(RGB(0.85, 0.82, 0.8))
        box(0.12, 0.62, 0.76, 0.04, dim(RGB(0.85, 0.75, 0.62)))                        // ฐาน
        box(0.32, 0.4, 0.36, 0.22, marble)                                             // ตัวอาคาร
        for x in [0.36, 0.56] { box(x, 0.46, 0.08, 0.16, shade) }                      // ซุ้มประตู
        fill(ellipse(w * 0.5, h * 0.52, w * 0.04, h * 0.08), shade)
        box(0.46, 0.52, 0.08, 0.1, shade)
        // โดมหัวหอม
        var dome = Path()
        dome.move(to: CGPoint(x: w * 0.4, y: h * 0.4))
        dome.addCurve(to: CGPoint(x: w * 0.5, y: h * 0.14), control1: CGPoint(x: w * 0.36, y: h * 0.26), control2: CGPoint(x: w * 0.48, y: h * 0.22))
        dome.addCurve(to: CGPoint(x: w * 0.6, y: h * 0.4), control1: CGPoint(x: w * 0.52, y: h * 0.22), control2: CGPoint(x: w * 0.64, y: h * 0.26))
        dome.closeSubpath()
        fill(dome, marble)
        box(0.498, 0.09, 0.004, 0.06, dim(RGB(0.85, 0.7, 0.35)))
        for x in [0.35, 0.65] { fill(ellipse(w * x, h * 0.38, w * 0.025, h * 0.04), marble) }
        for x in [0.17, 0.26, 0.74, 0.83] {                                            // หอคอย
            box(x - 0.008, 0.3, 0.016, 0.32, marble)
            fill(ellipse(w * x, h * 0.3, w * 0.012, h * 0.025), marble)
        }
        // สระน้ำและเงาสะท้อน
        let pool = CGRect(x: w * 0.4, y: h * 0.66, width: w * 0.2, height: h * 0.34)
        fill(CGRect(x: 0, y: h * 0.66, width: w, height: h * 0.34), dim(RGB(0.45, 0.65, 0.4)))
        fill(pool, dim(RGB(0.45, 0.62, 0.78)))
        fill(Path(CGRect(x: pool.minX + pool.width * 0.3, y: pool.minY, width: pool.width * 0.4, height: pool.height * 0.6)), Color.white.opacity(0.2))
        for i in 0..<5 {
            let y = pool.minY + 6 + Double(i) * pool.height / 6
            fill(CGRect(x: pool.minX + 4 + sin(t + Double(i)) * 4, y: y, width: pool.width - 12, height: 1), Color.white.opacity(0.3))
        }
        for x in [0.1, 0.3, 0.7, 0.9] { emoji("🌳", w * x, h * 0.98, h * 0.18) }
        birds(4, y: 0.2, speed: 10)
    }

    // MARK: ยุโรป

    /// ปารีส: หอไอเฟล หลังคาสังกะสีสีเทา กลางคืนหอระยิบระยับ
    func paris() {
        let iron = dim(RGB(0.45, 0.38, 0.32))
        poly([(0.4, 0.86), (0.48, 0.42), (0.52, 0.42), (0.6, 0.86), (0.565, 0.86), (0.5, 0.66), (0.435, 0.86)], iron)
        poly([(0.475, 0.44), (0.495, 0.12), (0.505, 0.12), (0.525, 0.44)], iron)
        box(0.455, 0.62, 0.09, 0.02, iron); box(0.47, 0.42, 0.06, 0.018, iron)
        box(0.4985, 0.06, 0.003, 0.06, iron)
        if night > 0.3 {
            for i in 0..<40 where rnd(i, 350 + Int(t * 4) % 7) < 0.35 {
                let fy = 0.12 + 0.72 * rnd(i, 351)
                let half = 0.012 + (fy - 0.12) * 0.13
                fill(ellipse(w * (0.5 + (rnd(i, 352) - 0.5) * 2 * half), h * fy, 1.6, 1.6), Color(red: 1, green: 0.95, blue: 0.7).opacity(night))
            }
            fill(ellipse(w * 0.5, h * 0.08, 4, 4), Color(red: 1, green: 0.95, blue: 0.7).opacity(night * (0.5 + 0.5 * sin(t * 3))))
        }
        for i in 0..<10 {                                                              // ตึกปารีส
            let x = Double(i) / 10, bh = 0.16 + 0.06 * rnd(i, 353)
            box(x, 1 - bh, 0.098, bh, dim(RGB(0.9, 0.85, 0.75)))
            poly([(x, 1 - bh), (x + 0.015, 1 - bh - 0.05), (x + 0.083, 1 - bh - 0.05), (x + 0.098, 1 - bh)], dim(RGB(0.48, 0.52, 0.58)))
            lit(x, 1 - bh + 0.02, 0.09, bh - 0.03, seed: i + 60)
        }
        birds(3, y: 0.25)
    }

    /// เวนิส: คลอง บ้านสีส้มชมพูสองฝั่ง หอระฆัง เรือกอนโดลาพายผ่าน
    func venice() {
        box(0.47, 0.18, 0.06, 0.4, dim(RGB(0.75, 0.4, 0.32)))                         // หอระฆัง
        poly([(0.465, 0.18), (0.5, 0.08), (0.535, 0.18)], dim(RGB(0.4, 0.55, 0.45)))
        box(0.48, 0.2, 0.04, 0.05, dim(RGB(0.95, 0.9, 0.8)))
        let colors = [RGB(0.92, 0.6, 0.4), RGB(0.95, 0.8, 0.55), RGB(0.85, 0.45, 0.4), RGB(0.95, 0.7, 0.65), RGB(0.8, 0.65, 0.5)]
        for side in 0..<2 {
            for i in 0..<3 {
                let x = side == 0 ? Double(i) * 0.12 : 0.64 + Double(i) * 0.12
                let bh = 0.38 + 0.12 * rnd(i + side * 5, 360)
                box(x, 0.66 - bh, 0.12, bh, dim(colors[(i + side * 2) % colors.count]))
                for r in 0..<3 { for c in 0..<2 {
                    let wx = x + 0.025 + Double(c) * 0.05, wy = 0.66 - bh + 0.05 + Double(r) * 0.1
                    box(wx, wy, 0.025, 0.05, night > 0.3 && rnd(i * 7 + r * 3 + c + side, 361) < 0.6
                        ? Color(red: 1, green: 0.85, blue: 0.5).opacity(0.85) : dim(RGB(0.35, 0.3, 0.3)))
                } }
            }
        }
        water(from: 0.66, RGB(0.3, 0.55, 0.55), RGB(0.2, 0.4, 0.42))
        // กอนโดลา
        let gx = w * 0.5 + sin(t / 8) * w * 0.28, gy = h * 0.82
        var boat = Path()
        boat.move(to: CGPoint(x: gx - 34, y: gy - 6))
        boat.addQuadCurve(to: CGPoint(x: gx + 34, y: gy - 8), control: CGPoint(x: gx, y: gy + 10))
        boat.addLine(to: CGPoint(x: gx + 30, y: gy - 4)); boat.addQuadCurve(to: CGPoint(x: gx - 30, y: gy - 3), control: CGPoint(x: gx, y: gy + 4))
        boat.closeSubpath()
        fill(boat, dim(RGB(0.08, 0.08, 0.1)))
        box((gx + 12) / w, (gy - 26) / h, 0.006, 22 / h, dim(RGB(0.15, 0.15, 0.2)))
        fill(ellipse(gx + 13, gy - 28, 3, 3), dim(RGB(0.15, 0.15, 0.2)))
        var oar = Path()
        oar.move(to: CGPoint(x: gx + 14, y: gy - 20)); oar.addLine(to: CGPoint(x: gx + 26 + sin(t * 2) * 4, y: gy + 6))
        ctx.stroke(oar, with: .color(dim(RGB(0.5, 0.35, 0.2))), lineWidth: 1.5)
    }

    /// บาร์เซโลนา: ยอดโบสถ์ทรงข้าวโพดหลายยอด ปั้นจั่น เมืองสีอิฐ
    func barcelona() {
        hills(base: h * 0.6, amp: h * 0.06, freq: 1.5, phase: 0.8, color: dim(RGB(0.55, 0.62, 0.6)))
        let stone = dim(RGB(0.82, 0.72, 0.58))
        let spires: [(Double, Double, Double)] = [(0.36, 0.22, 0.04), (0.42, 0.14, 0.045), (0.5, 0.06, 0.05), (0.58, 0.14, 0.045), (0.64, 0.22, 0.04)]
        for (x, top, sw) in spires {
            var p = Path()
            p.move(to: CGPoint(x: (x - sw / 2) * w, y: h * 0.7))
            p.addLine(to: CGPoint(x: (x - sw / 2) * w, y: h * (top + 0.15)))
            p.addQuadCurve(to: CGPoint(x: x * w, y: top * h), control: CGPoint(x: (x - sw / 2) * w, y: h * (top + 0.03)))
            p.addQuadCurve(to: CGPoint(x: (x + sw / 2) * w, y: h * (top + 0.15)), control: CGPoint(x: (x + sw / 2) * w, y: h * (top + 0.03)))
            p.addLine(to: CGPoint(x: (x + sw / 2) * w, y: h * 0.7)); p.closeSubpath()
            fill(p, stone)
            for k in 0..<5 { box(x - 0.004, top + 0.08 + Double(k) * 0.08, 0.008, 0.03, dim(RGB(0.5, 0.42, 0.35))) }
            fill(ellipse(x * w, top * h, 3, 3), dim(RGB(0.95, 0.75, 0.3)))
        }
        box(0.33, 0.45, 0.34, 0.25, stone)
        // ปั้นจั่นหมุนช้าๆ (โบสถ์ยังสร้างไม่เสร็จ)
        box(0.72, 0.12, 0.008, 0.56, dim(RGB(0.9, 0.6, 0.2)))
        let a = sin(t / 5) * 0.3
        var jib = Path()
        jib.move(to: CGPoint(x: w * 0.724, y: h * 0.13)); jib.addLine(to: CGPoint(x: w * 0.724 - cos(a) * w * 0.16, y: h * 0.13 + sin(a) * 6))
        ctx.stroke(jib, with: .color(dim(RGB(0.9, 0.6, 0.2))), lineWidth: 3)
        for i in 0..<12 {
            let x = Double(i) / 12, bh = 0.12 + 0.1 * rnd(i, 370)
            box(x, 1 - bh, 0.08, bh, dim(RGB(0.85, 0.6, 0.45).mix(RGB(0.95, 0.85, 0.7), rnd(i, 371))))
            lit(x, 1 - bh, 0.075, bh, seed: i + 80)
        }
    }

    /// นอยชวานชไตน์: ปราสาทขาวหลังคาฟ้าบนเขาป่าสน ภูเขาด้านหลัง หมอกลอย
    func neuschwanstein() {
        poly([(0, 0.55), (0.2, 0.28), (0.38, 0.5), (0.6, 0.22), (0.8, 0.45), (1, 0.3), (1, 0.7), (0, 0.7)], dim(RGB(0.55, 0.6, 0.72)))
        poly([(0.6, 0.22), (0.56, 0.28), (0.6, 0.27), (0.64, 0.29)], dim(RGB(0.95, 0.96, 1)))
        hills(base: h * 0.75, amp: h * 0.2, freq: 1.2, phase: 2.2, color: dim(RGB(0.25, 0.42, 0.3)))
        let white = dim(RGB(0.95, 0.94, 0.9)), roof = dim(RGB(0.3, 0.42, 0.65))
        box(0.42, 0.38, 0.2, 0.18, white)
        poly([(0.42, 0.38), (0.52, 0.3), (0.62, 0.38)], roof)
        for (x, top, tw) in [(0.4, 0.3, 0.035), (0.6, 0.24, 0.04), (0.66, 0.34, 0.03), (0.48, 0.27, 0.03)] {
            box(x - tw / 2, top, tw, 0.56 - top, white)
            poly([(x - tw / 2 - 0.006, top), (x, top - 0.09), (x + tw / 2 + 0.006, top)], roof)
        }
        for r in 0..<2 { for c in 0..<5 {
            box(0.44 + Double(c) * 0.035, 0.42 + Double(r) * 0.06, 0.012, 0.03,
                night > 0.3 ? Color(red: 1, green: 0.85, blue: 0.5).opacity(0.9) : dim(RGB(0.4, 0.4, 0.45)))
        } }
        for i in 0..<8 { emoji("🌲", w * (0.04 + 0.13 * Double(i)), h * (0.98 + 0.03 * rnd(i, 380)), h * (0.2 + 0.08 * rnd(i, 381))) }
        for i in 0..<3 {
            let x = wrap(rnd(i, 382) * w + t * 5, w + 200) - 100
            fill(ellipse(x, h * (0.6 + 0.06 * Double(i)), 100, 9), Color.white.opacity(0.25 * (1 - night * 0.5)))
        }
    }

    /// เนเธอร์แลนด์: กังหันลมใบหมุน ทุ่งทิวลิปเป็นแถบสี คลองเล็ก
    func windmills() {
        fill(CGRect(x: 0, y: h * 0.6, width: w, height: h * 0.4), dim(RGB(0.45, 0.68, 0.38)))
        let tulip = [RGB(0.95, 0.3, 0.35), RGB(0.98, 0.8, 0.25), RGB(0.95, 0.55, 0.75), RGB(0.6, 0.35, 0.75), RGB(0.98, 0.55, 0.2)]
        for i in 0..<5 {                                                               // แถบทิวลิปมุ่งสู่ขอบฟ้า
            let x0 = -0.3 + Double(i) * 0.36, x1 = 0.38 + Double(i) * 0.06
            poly([(x0, 1), (x0 + 0.2, 1), (x1 + 0.04, 0.62), (x1, 0.62)], dim(tulip[i]))
        }
        box(0, 0.6, 1, 0.025, dim(RGB(0.4, 0.6, 0.75)))                               // คลอง
        for (x, s) in [(0.22, 1.0), (0.7, 0.75), (0.9, 0.5)] {
            let base = 0.62, top = base - 0.3 * s
            poly([(x - 0.04 * s, base), (x - 0.025 * s, top), (x + 0.025 * s, top), (x + 0.04 * s, base)], dim(RGB(0.55, 0.38, 0.28)))
            poly([(x - 0.032 * s, top), (x, top - 0.06 * s), (x + 0.032 * s, top)], dim(RGB(0.3, 0.25, 0.22)))
            let hub = CGPoint(x: x * w, y: (top + 0.01) * h)
            let len = h * 0.2 * s
            for k in 0..<4 {
                let a = t * 0.8 * (1 + s * 0.2) + Double(k) * .pi / 2
                var blade = Path()
                let tip = CGPoint(x: hub.x + cos(a) * len, y: hub.y + sin(a) * len)
                let n = CGPoint(x: -sin(a) * len * 0.12, y: cos(a) * len * 0.12)
                blade.move(to: hub); blade.addLine(to: tip)
                blade.addLine(to: CGPoint(x: tip.x + n.x, y: tip.y + n.y))
                blade.addLine(to: CGPoint(x: hub.x + n.x * 0.4, y: hub.y + n.y * 0.4)); blade.closeSubpath()
                fill(blade, dim(RGB(0.95, 0.93, 0.88)))
            }
            fill(ellipse(hub.x, hub.y, 3, 3), dim(RGB(0.2, 0.2, 0.2)))
        }
    }

    /// ซานโตรินี: บ้านขาวโดมฟ้าบนหน้าผา ทะเลสีคราม เรือใบ
    func santorini() {
        water(from: 0.5, RGB(0.15, 0.4, 0.7), RGB(0.1, 0.3, 0.6))
        emoji("⛵", w - wrap(t * 6 + w * 0.3, w + 100) + 50, h * 0.62, h * 0.09, flip: true)
        poly([(0, 0.55), (0.35, 0.6), (0.55, 0.78), (0.6, 1), (0, 1)], dim(RGB(0.6, 0.45, 0.38)))
        let houses: [(Double, Double, Double)] = [(0.02, 0.5, 0.1), (0.13, 0.54, 0.09), (0.24, 0.6, 0.1), (0.06, 0.66, 0.11), (0.2, 0.72, 0.09),
                                                  (0.33, 0.7, 0.1), (0.1, 0.8, 0.1), (0.3, 0.84, 0.12), (0.45, 0.85, 0.09), (0.0, 0.9, 0.12)]
        for (k, hs) in houses.enumerated() {
            let (x, y, hw) = hs
            box(x, y, hw, 0.08, dim(RGB(0.98, 0.98, 0.97)))
            box(x + hw * 0.35, y + 0.03, hw * 0.2, 0.04,
                night > 0.3 ? Color(red: 1, green: 0.85, blue: 0.5).opacity(0.9) : dim(RGB(0.25, 0.45, 0.75)))
            if k % 3 == 0 {
                fill(ellipse((x + hw / 2) * w, y * h, hw * w * 0.3, h * 0.04), dim(RGB(0.1, 0.37, 0.69)))
                box(x + hw * 0.2, y, hw * 0.6, 0.012, dim(RGB(0.98, 0.98, 0.97)))
            }
        }
    }

    // MARK: อเมริกา ตะวันออกกลาง โอเชียเนีย

    /// แคนาดา: ทะเลสาบในป่าสน ภูเขาหิมะ เรือแคนูพายผ่าน
    func canadaLake() {
        poly([(0, 0.5), (0.25, 0.2), (0.42, 0.42), (0.62, 0.15), (0.85, 0.4), (1, 0.3), (1, 0.6), (0, 0.6)], dim(RGB(0.5, 0.55, 0.65)))
        poly([(0.25, 0.2), (0.2, 0.27), (0.25, 0.26), (0.3, 0.27)], dim(RGB(0.97, 0.98, 1)))
        poly([(0.62, 0.15), (0.56, 0.24), (0.62, 0.22), (0.68, 0.24)], dim(RGB(0.97, 0.98, 1)))
        for i in 0..<22 {                                                              // ป่าสนริมทะเลสาบ
            let x = Double(i) / 21, s = 0.1 + 0.06 * rnd(i, 390)
            poly([(x - 0.025, 0.62), (x, 0.62 - s), (x + 0.025, 0.62)], dim(RGB(0.15, 0.32, 0.22).mix(RGB(0.2, 0.4, 0.28), rnd(i, 391))))
        }
        water(from: 0.62, RGB(0.3, 0.5, 0.6), RGB(0.18, 0.32, 0.42))
        for i in 0..<22 {                                                              // เงาสะท้อน
            let x = Double(i) / 21, s = (0.1 + 0.06 * rnd(i, 390)) * 0.6
            poly([(x - 0.025, 0.62), (x, 0.62 + s), (x + 0.025, 0.62)], dim(RGB(0.15, 0.3, 0.25)).opacity(0.35))
        }
        let cx = wrap(t * 10 + w * 0.4, w + 100) - 50, cy = h * 0.84
        var canoe = Path()
        canoe.move(to: CGPoint(x: cx - 26, y: cy - 4)); canoe.addQuadCurve(to: CGPoint(x: cx + 26, y: cy - 4), control: CGPoint(x: cx, y: cy + 8))
        canoe.closeSubpath()
        fill(canoe, dim(RGB(0.8, 0.25, 0.2)))
        fill(ellipse(cx, cy - 10, 4, 6), dim(RGB(0.2, 0.3, 0.5)))
        var paddle = Path()
        paddle.move(to: CGPoint(x: cx - 4, y: cy - 14)); paddle.addLine(to: CGPoint(x: cx - 14 + sin(t * 2) * 6, y: cy + 4))
        ctx.stroke(paddle, with: .color(dim(RGB(0.6, 0.45, 0.25))), lineWidth: 1.6)
        if night > 0.5 {
            for i in 0..<2 {                                                           // แสงเหนือจางๆ
                let y = h * (0.12 + 0.06 * Double(i))
                var band = Path(); band.move(to: CGPoint(x: 0, y: y))
                for k in 0...20 { let x = w * Double(k) / 20; band.addLine(to: CGPoint(x: x, y: y + sin(x / 50 + t * 0.4 + Double(i)) * 10)) }
                ctx.stroke(band, with: .color(Color(red: 0.4, green: 1, blue: 0.7).opacity(0.25 * night)), lineWidth: 14)
            }
        }
    }

    /// เม็กซิโก: พีระมิดขั้นบันไดของชาวมายา ป่าเขตร้อน นกบิน
    func mayanPyramid() {
        hills(base: h * 0.7, amp: h * 0.06, freq: 3, phase: 1, color: dim(RGB(0.3, 0.5, 0.32)))
        let stone = RGB(0.78, 0.72, 0.6)
        for k in 0..<6 {
            let inset = Double(k) * 0.04, y = 0.78 - Double(k + 1) * 0.07
            box(0.22 + inset, y, 0.56 - inset * 2, 0.07, dim(stone.mix(RGB(0.6, 0.55, 0.45), Double(k % 2) * 0.4)))
        }
        poly([(0.46, 0.78), (0.47, 0.36), (0.53, 0.36), (0.54, 0.78)], dim(RGB(0.68, 0.62, 0.5)))  // บันได
        for k in 0..<12 { box(0.465, 0.38 + Double(k) * 0.034, 0.07, 0.005, dim(RGB(0.55, 0.5, 0.4))) }
        box(0.43, 0.22, 0.14, 0.14, dim(stone))                                        // วิหารบนยอด
        box(0.48, 0.27, 0.04, 0.09, dim(RGB(0.3, 0.25, 0.2)))
        box(0.42, 0.21, 0.16, 0.02, dim(RGB(0.65, 0.58, 0.48)))
        fill(CGRect(x: 0, y: h * 0.78, width: w, height: h * 0.22), dim(RGB(0.55, 0.62, 0.4)))
        for i in 0..<6 { emoji(i % 2 == 0 ? "🌴" : "🌳", w * (i < 3 ? 0.03 + 0.07 * Double(i) : 0.8 + 0.07 * Double(i - 3)), h * 1.0, h * (0.2 + 0.08 * rnd(i, 400))) }
        emoji("🦜", w * 0.2 + sin(t / 3) * 30, h * 0.3 + cos(t / 2) * 8, h * 0.07)
    }

    /// คัปปาโดเกีย: แท่งหินรูปเห็ด บอลลูนลมร้อนลอยขึ้นลง
    func cappadocia() {
        hills(base: h * 0.62, amp: h * 0.08, freq: 2, phase: 0.4, color: dim(RGB(0.85, 0.7, 0.55)))
        let rock = RGB(0.9, 0.78, 0.62)
        for (k, c) in [(0.08, 0.22), (0.2, 0.3), (0.32, 0.2), (0.68, 0.26), (0.8, 0.34), (0.92, 0.22)].enumerated() {
            let (x, s) = c
            var p = Path()
            p.move(to: CGPoint(x: (x - 0.05) * w, y: h))
            p.addQuadCurve(to: CGPoint(x: x * w, y: h * (1 - s - 0.16)), control: CGPoint(x: (x - 0.02) * w, y: h * (1 - s * 0.6)))
            p.addQuadCurve(to: CGPoint(x: (x + 0.05) * w, y: h), control: CGPoint(x: (x + 0.02) * w, y: h * (1 - s * 0.6)))
            p.closeSubpath()
            fill(p, dim(rock.mix(RGB(0.8, 0.6, 0.45), rnd(k, 410))))
            fill(ellipse(x * w, h * (1 - s - 0.16), w * 0.024, h * 0.022), dim(RGB(0.55, 0.42, 0.32)))
            box(x - 0.006, 0.9 - s * 0.35, 0.012, 0.03, night > 0.3 ? Color(red: 1, green: 0.8, blue: 0.45).opacity(0.9) : dim(RGB(0.3, 0.22, 0.18)))
        }
        let colors = [RGB(0.95, 0.35, 0.3), RGB(0.98, 0.75, 0.25), RGB(0.35, 0.6, 0.9), RGB(0.6, 0.4, 0.8), RGB(0.3, 0.75, 0.55)]
        for i in 0..<5 {
            let x = w * (0.12 + 0.19 * Double(i)) + sin(t / 7 + Double(i)) * 10
            let y = h * (0.22 + 0.2 * rnd(i, 411)) + sin(t / 4 + Double(i) * 1.3) * h * 0.04
            let r = h * (0.05 + 0.03 * rnd(i, 412))
            fill(ellipse(x, y, r * 0.85, r), dim(colors[i]))
            fill(Path(CGRect(x: x - r * 0.1, y: y - r, width: r * 0.2, height: r * 2)), dim(colors[(i + 2) % 5]).opacity(0.6))
            var lines = Path()
            lines.move(to: CGPoint(x: x - r * 0.6, y: y + r * 0.6)); lines.addLine(to: CGPoint(x: x - r * 0.2, y: y + r * 1.4))
            lines.move(to: CGPoint(x: x + r * 0.6, y: y + r * 0.6)); lines.addLine(to: CGPoint(x: x + r * 0.2, y: y + r * 1.4))
            ctx.stroke(lines, with: .color(dim(RGB(0.3, 0.25, 0.2))), lineWidth: 0.8)
            fill(CGRect(x: x - r * 0.22, y: y + r * 1.4, width: r * 0.44, height: r * 0.3), dim(RGB(0.5, 0.35, 0.2)))
            if night > 0.3 { fill(ellipse(x, y + r * 0.9, r * 0.3, r * 0.3), Color.orange.opacity(0.6 * night * (0.6 + 0.4 * sin(t * 5 + Double(i))))) }
        }
    }

    /// ซิดนีย์: โอเปร่าเฮาส์หลังคาเปลือกหอย สะพานฮาร์เบอร์ เรือเฟอร์รี่
    func sydney() {
        // สะพานโค้ง
        var arch = Path()
        arch.move(to: CGPoint(x: w * 0.5, y: h * 0.58))
        arch.addQuadCurve(to: CGPoint(x: w * 1.05, y: h * 0.58), control: CGPoint(x: w * 0.78, y: h * 0.1))
        ctx.stroke(arch, with: .color(dim(RGB(0.4, 0.42, 0.48))), lineWidth: max(4, h * 0.02))
        box(0.5, 0.5, 0.55, 0.015, dim(RGB(0.4, 0.42, 0.48)))
        for k in 0..<10 {
            let x = 0.55 + Double(k) * 0.05
            let f = (x - 0.5) / 0.55
            let top = 0.58 - 4 * f * (1 - f) * 0.24
            box(x, top, 0.003, 0.5 - top, dim(RGB(0.4, 0.42, 0.48)))
        }
        box(0.5, 0.42, 0.03, 0.16, dim(RGB(0.7, 0.65, 0.55)))
        water(from: 0.58, RGB(0.2, 0.45, 0.65), RGB(0.12, 0.3, 0.5))
        // โอเปร่าเฮาส์
        box(0.08, 0.62, 0.42, 0.06, dim(RGB(0.8, 0.7, 0.58)))
        let shell = dim(RGB(0.98, 0.97, 0.94)), edge = dim(RGB(0.85, 0.84, 0.8))
        for (x, sh, sw) in [(0.12, 0.2, 0.1), (0.2, 0.26, 0.12), (0.3, 0.22, 0.1), (0.38, 0.16, 0.09)] {
            var p = Path()
            p.move(to: CGPoint(x: x * w, y: h * 0.62))
            p.addQuadCurve(to: CGPoint(x: (x + sw * 0.8) * w, y: h * (0.62 - sh)), control: CGPoint(x: (x + sw * 0.1) * w, y: h * (0.62 - sh * 0.7)))
            p.addQuadCurve(to: CGPoint(x: (x + sw) * w, y: h * 0.62), control: CGPoint(x: (x + sw * 0.95) * w, y: h * (0.62 - sh * 0.5)))
            p.closeSubpath()
            fill(p, shell)
            ctx.stroke(p, with: .color(edge), lineWidth: 1)
        }
        if night > 0.3 { box(0.08, 0.6, 0.42, 0.02, Color(red: 1, green: 0.85, blue: 0.5).opacity(0.5 * night)) }
        // เรือเฟอร์รี่สีเขียวเหลือง
        let fx = w - wrap(t * 14 + w * 0.3, w + 140) + 70, fy = h * 0.82
        fill(Path(roundedRect: CGRect(x: fx - 28, y: fy - 6, width: 56, height: 10), cornerRadius: 3), dim(RGB(0.15, 0.45, 0.3)))
        fill(Path(roundedRect: CGRect(x: fx - 20, y: fy - 14, width: 40, height: 8), cornerRadius: 2), dim(RGB(0.95, 0.85, 0.4)))
        if night > 0.3 { for k in 0..<4 { fill(ellipse(fx - 14 + Double(k) * 9, fy - 10, 1.6, 1.6), Color.yellow.opacity(night)) } }
    }
}
