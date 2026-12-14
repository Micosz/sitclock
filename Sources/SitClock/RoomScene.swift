// RoomScene — วาดห้อง: ผนัง พื้น หน้าต่าง (วิว) ผ้าม่าน ไฟ ของแต่ง เฟอร์นิเจอร์ และตำแหน่งยืนของเพื่อนร่วมห้อง

import SwiftUI
import SitCore

/// สีและลวดลายของผนัง พื้น ม่าน พรม
enum RoomPalette {
    static func wall(_ id: String?) -> (base: RGB, accent: RGB) {
        switch id {
        case "wall.cream": return (RGB(0.97, 0.92, 0.82), RGB(0.9, 0.84, 0.72))
        case "wall.sage": return (RGB(0.74, 0.82, 0.72), RGB(0.66, 0.75, 0.64))
        case "wall.blush": return (RGB(0.97, 0.84, 0.81), RGB(0.92, 0.76, 0.74))
        case "wall.sky": return (RGB(0.79, 0.88, 0.96), RGB(0.7, 0.81, 0.92))
        case "wall.navy": return (RGB(0.2, 0.26, 0.4), RGB(0.16, 0.21, 0.33))
        case "wall.stripes": return (RGB(0.97, 0.93, 0.86), RGB(0.86, 0.78, 0.9))
        case "wall.wood": return (RGB(0.74, 0.57, 0.4), RGB(0.6, 0.45, 0.3))
        case "wall.brick": return (RGB(0.72, 0.4, 0.32), RGB(0.86, 0.8, 0.74))
        case "wall.stars": return (RGB(0.16, 0.2, 0.36), RGB(1, 0.88, 0.5))
        default: return (RGB(0.95, 0.94, 0.92), RGB(0.88, 0.87, 0.85))
        }
    }

    static func floor(_ id: String?) -> (base: RGB, accent: RGB) {
        switch id {
        case "floor.walnut": return (RGB(0.47, 0.32, 0.22), RGB(0.38, 0.25, 0.17))
        case "floor.tiles": return (RGB(0.92, 0.91, 0.88), RGB(0.55, 0.68, 0.74))
        case "floor.carpet": return (RGB(0.62, 0.57, 0.66), RGB(0.57, 0.52, 0.61))
        case "floor.tatami": return (RGB(0.8, 0.79, 0.57), RGB(0.3, 0.42, 0.32))
        case "floor.marble": return (RGB(0.93, 0.93, 0.94), RGB(0.75, 0.75, 0.78))
        default: return (RGB(0.82, 0.66, 0.46), RGB(0.72, 0.56, 0.38))
        }
    }

    static func curtain(_ id: String?) -> RGB {
        switch id {
        case "curtain.sheer": return RGB(1, 1, 1)
        case "curtain.pink": return RGB(0.96, 0.7, 0.76)
        case "curtain.navy": return RGB(0.22, 0.28, 0.45)
        case "curtain.vines": return RGB(0.6, 0.75, 0.55)
        default: return RGB(0.88, 0.8, 0.68)
        }
    }

    static func rug(_ id: String?) -> (base: RGB, accent: RGB) {
        switch id {
        case "rug.pink": return (RGB(0.96, 0.72, 0.77), RGB(1, 0.85, 0.88))
        case "rug.stripes": return (RGB(0.4, 0.6, 0.75), RGB(0.95, 0.9, 0.8))
        case "rug.cloud": return (RGB(0.98, 0.98, 1), RGB(0.88, 0.9, 0.96))
        case "rug.persian": return (RGB(0.58, 0.16, 0.18), RGB(0.9, 0.72, 0.36))
        default: return (RGB(0.9, 0.82, 0.7), RGB(0.82, 0.73, 0.6))
        }
    }
}

struct RoomScene<Roommate: View, Bubble: View>: View {
    let room: RoomState
    var date: Date
    var animated = true
    /// โหมดแต่งห้อง: วาดกรอบเส้นประทุกช่อง แล้วส่งช่องที่คลิกออกไป
    var editing = false
    var selected: RoomSlot? = nil
    var onSelect: (RoomSlot) -> Void = { _ in }
    @ViewBuilder var roommate: () -> Roommate
    @ViewBuilder var bubble: () -> Bubble

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let floorTop = h * 0.72
            let win = CGRect(x: w * 0.3, y: h * 0.1, width: w * 0.36, height: h * 0.46)
            let night = Sky.at(Sky.hour(of: date)).night
            let view = room.viewID
            let indoorNight = view == "view.space" || view == "view.aurora" ? max(night, 0.7) : night

            ZStack(alignment: .topLeading) {
                Canvas { ctx, size in
                    paintWall(ctx, CGRect(x: 0, y: 0, width: size.width, height: floorTop))
                    paintFloor(ctx, CGRect(x: 0, y: floorTop, width: size.width, height: size.height - floorTop))
                    if let rug = room.equipped(.rug) { paintRug(ctx, rug.id, w: w, h: h, floorTop: floorTop) }
                }

                windowFrame(win, h: h)

                if let c = room.equipped(.curtain) { curtains(c.id, win: win, h: h) }
                if let lamp = room.equipped(.lamp) { lampView(lamp, win: win, w: w, h: h) }
                if let d = room.equipped(.wallDecor) { item(d, size: h * 0.13).position(x: w * 0.13, y: h * 0.34) }
                if let s = room.equipped(.sill) {
                    item(s, size: h * 0.085).position(x: win.maxX - win.width * 0.2, y: win.maxY + h * 0.004 - h * 0.045)
                }
                if let l = room.equipped(.leftFurniture) { item(l, size: h * 0.25).position(x: w * 0.11, y: h * 0.78) }
                if let r = room.equipped(.rightFurniture) { item(r, size: h * 0.25).position(x: w * 0.89, y: h * 0.78) }

                // กลางคืนห้องจะมืดลงนิด (มีไฟก็สว่างอุ่นๆ)
                Rectangle().fill(Color(red: 0.05, green: 0.06, blue: 0.15).opacity(indoorNight * (room.equipped(.lamp) == nil ? 0.32 : 0.16)))
                    .allowsHitTesting(false)
                if room.equipped(.lamp) != nil && indoorNight > 0.3 {
                    RadialGradient(colors: [Color(red: 1, green: 0.8, blue: 0.5).opacity(0.25 * indoorNight), .clear],
                                   center: UnitPoint(x: 0.5, y: 0.3), startRadius: 0, endRadius: w * 0.6)
                        .allowsHitTesting(false)
                }

                roommate()
                    .frame(width: h * 0.42, height: h * 0.62)
                    .position(x: w * 0.33, y: h * 0.69)
                bubble()
                    .frame(width: w * 0.34, alignment: .leading)
                    .position(x: w * 0.41 + w * 0.17, y: h * 0.38)

                if editing { editFrames(w: w, h: h) }
            }
            .frame(width: w, height: h)
        }
    }

    // MARK: โหมดแต่ง

    private func editFrames(w: CGFloat, h: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(RoomLayout.editOrder, id: \.self) { slot in
                ForEach(Array(RoomLayout.frames(slot).enumerated()), id: \.offset) { i, f in
                    let r = CGRect(x: f.minX * w, y: f.minY * h, width: f.width * w, height: f.height * h)
                    SlotFrame(title: slot.title, empty: room.equipped(slot) == nil, selected: selected == slot,
                              showLabel: i == 0, compact: w < 600)
                        .frame(width: r.width, height: r.height)
                        .contentShape(Rectangle())
                        .onTapGesture { onSelect(slot) }
                        .position(x: r.midX, y: r.midY)
                }
            }
        }
        .frame(width: w, height: h)
    }

    // MARK: ชิ้นส่วน

    private func item(_ i: RoomItem, size: CGFloat) -> some View {
        Text(i.emoji ?? "✨").font(.system(size: size)).shadow(color: .black.opacity(0.18), radius: 3, y: 3)
    }

    private func windowFrame(_ win: CGRect, h: CGFloat) -> some View {
        let woodFrame = ["wall.wood", "wall.brick"].contains(room.equipped(.wall)?.id ?? "")
        let frameColor = woodFrame ? Color(red: 0.42, green: 0.28, blue: 0.18) : Color(red: 0.98, green: 0.97, blue: 0.95)
        let t = max(6, h * 0.016)
        return ZStack {
            WindowScene(viewID: room.viewID, date: date, animated: animated)
                .frame(width: win.width, height: win.height)
                .clipped()
            // กระจกสะท้อนแสง
            LinearGradient(colors: [.white.opacity(0.14), .clear, .white.opacity(0.06), .clear],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            // ไม้กั้นกลางหน้าต่าง
            Rectangle().fill(frameColor).frame(width: t * 0.7, height: win.height)
            Rectangle().fill(frameColor).frame(width: win.width, height: t * 0.7).offset(y: -win.height * 0.12)
        }
        .frame(width: win.width, height: win.height)
        .overlay(Rectangle().strokeBorder(frameColor, lineWidth: t))
        .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
        .overlay(alignment: .bottom) {
            // ขอบหน้าต่าง
            RoundedRectangle(cornerRadius: 2).fill(frameColor)
                .frame(width: win.width + t * 4, height: t * 1.4)
                .shadow(color: .black.opacity(0.2), radius: 2, y: 2)
                .offset(y: t * 0.7)
        }
        .position(x: win.midX, y: win.midY)
    }

    private func curtains(_ id: String, win: CGRect, h: CGFloat) -> some View {
        let c = RoomPalette.curtain(id)
        let sheer = id == "curtain.sheer"
        let cw = win.width * 0.2, ch = win.height * 1.18
        let panel = { (flip: Bool) -> AnyView in
            AnyView(
                ZStack(alignment: .top) {
                    CurtainShape(flip: flip)
                        .fill(LinearGradient(colors: (0..<6).flatMap { i in
                            [c.color, c.mix(RGB(0, 0, 0), i % 2 == 0 ? 0.12 : 0.04).color]
                        }, startPoint: .leading, endPoint: .trailing))
                        .opacity(sheer ? 0.55 : 1)
                    if id == "curtain.vines" {
                        VStack(spacing: ch * 0.12) { ForEach(0..<6, id: \.self) { _ in Text("🌿").font(.system(size: cw * 0.35)) } }
                            .padding(.top, 6)
                    }
                }
                .frame(width: cw, height: ch)
            )
        }
        return ZStack(alignment: .topLeading) {
            // ราวม่าน
            Capsule().fill(Color(red: 0.35, green: 0.25, blue: 0.18))
                .frame(width: win.width + cw * 1.6, height: max(4, h * 0.012))
                .position(x: win.midX, y: win.minY - h * 0.03)
            panel(false).position(x: win.minX - cw * 0.2, y: win.minY - h * 0.03 + ch / 2)
            panel(true).position(x: win.maxX + cw * 0.2, y: win.minY - h * 0.03 + ch / 2)
        }
    }

    @ViewBuilder
    private func lampView(_ lamp: RoomItem, win: CGRect, w: CGFloat, h: CGFloat) -> some View {
        if lamp.id == "lamp.fairy" {
            FairyLights(animated: animated)
                .frame(width: win.width + w * 0.08, height: h * 0.07)
                .position(x: win.midX, y: win.minY - h * 0.005)
        } else {
            VStack(spacing: 0) {
                Rectangle().fill(Color.black.opacity(0.45)).frame(width: 1.5, height: h * 0.1)
                Text(lamp.emoji ?? "💡").font(.system(size: h * 0.08))
            }
            .position(x: w * 0.2, y: h * 0.1)
        }
    }

    // MARK: ลวดลาย (Canvas)

    private func paintWall(_ ctx: GraphicsContext, _ r: CGRect) {
        let id = room.equipped(.wall)?.id
        let p = RoomPalette.wall(id)
        ctx.fill(Path(r), with: .color(p.base.color))
        switch id {
        case "wall.stripes":
            var x = 0.0
            while x < r.width { ctx.fill(Path(CGRect(x: x, y: 0, width: 14, height: r.height)), with: .color(p.accent.color.opacity(0.6))); x += 40 }
        case "wall.wood":
            var x = 0.0
            while x < r.width { ctx.fill(Path(CGRect(x: x, y: 0, width: 1.5, height: r.height)), with: .color(p.accent.color)); x += 26 }
        case "wall.brick":
            let bh = 16.0, bw = 40.0
            var row = 0
            var y = 0.0
            while y < r.height {
                ctx.fill(Path(CGRect(x: 0, y: y, width: r.width, height: 2)), with: .color(p.accent.color))
                var x = row % 2 == 0 ? 0.0 : -bw / 2
                while x < r.width { ctx.fill(Path(CGRect(x: x, y: y, width: 2, height: bh)), with: .color(p.accent.color)); x += bw }
                y += bh; row += 1
            }
        case "wall.stars":
            for i in 0..<40 {
                let x = rnd(i, 200) * r.width, y = rnd(i, 201) * r.height
                ctx.draw(Text("✦").font(.system(size: 6 + 6 * rnd(i, 202))).foregroundColor(p.accent.color.opacity(0.7)), at: CGPoint(x: x, y: y))
            }
        default:
            break
        }
        // บัวผนัง
        ctx.fill(Path(CGRect(x: 0, y: r.maxY - 8, width: r.width, height: 8)), with: .color(Color.white.opacity(0.75)))
        ctx.fill(Path(CGRect(x: 0, y: r.maxY - 1, width: r.width, height: 1)), with: .color(Color.black.opacity(0.15)))
    }

    private func paintFloor(_ ctx: GraphicsContext, _ r: CGRect) {
        let id = room.equipped(.floor)?.id
        let p = RoomPalette.floor(id)
        ctx.fill(Path(r), with: .color(p.base.color))
        switch id {
        case "floor.tiles":
            let s = 34.0
            var y = r.minY, row = 0
            while y < r.maxY {
                var x = 0.0, col = 0
                while x < r.width {
                    if (row + col) % 2 == 0 { ctx.fill(Path(CGRect(x: x, y: y, width: s, height: s)), with: .color(p.accent.color.opacity(0.55))) }
                    x += s; col += 1
                }
                y += s; row += 1
            }
        case "floor.carpet":
            break
        case "floor.tatami":
            var x = 0.0
            while x < r.width {
                ctx.stroke(Path(CGRect(x: x, y: r.minY + 3, width: 110, height: r.height - 6)), with: .color(p.accent.color), lineWidth: 3)
                x += 110
            }
        case "floor.marble":
            for i in 0..<8 {
                var path = Path()
                let x0 = rnd(i, 210) * r.width
                path.move(to: CGPoint(x: x0, y: r.minY))
                path.addCurve(to: CGPoint(x: x0 + 80, y: r.maxY), control1: CGPoint(x: x0 + 40, y: r.minY + 20), control2: CGPoint(x: x0 - 10, y: r.maxY - 20))
                ctx.stroke(path, with: .color(p.accent.color.opacity(0.6)), lineWidth: 0.8)
            }
        default: // พื้นไม้
            var y = r.minY, row = 0
            while y < r.maxY {
                ctx.fill(Path(CGRect(x: 0, y: y, width: r.width, height: 1)), with: .color(p.accent.color))
                var x = row % 2 == 0 ? 0.0 : 70.0
                while x < r.width { ctx.fill(Path(CGRect(x: x, y: y, width: 1, height: 18)), with: .color(p.accent.color)); x += 140 }
                y += 18; row += 1
            }
        }
        // เงาตรงมุมผนัง
        ctx.fill(Path(CGRect(x: 0, y: r.minY, width: r.width, height: 10)),
                 with: .linearGradient(Gradient(colors: [.black.opacity(0.15), .clear]),
                                       startPoint: CGPoint(x: 0, y: r.minY), endPoint: CGPoint(x: 0, y: r.minY + 10)))
    }

    private func paintRug(_ ctx: GraphicsContext, _ id: String, w: CGFloat, h: CGFloat, floorTop: CGFloat) {
        let p = RoomPalette.rug(id)
        let cx = w * 0.5, cy = floorTop + (h - floorTop) * 0.55
        let rw = w * 0.22, rh = (h - floorTop) * 0.3
        let oval = Path(ellipseIn: CGRect(x: cx - rw, y: cy - rh, width: rw * 2, height: rh * 2))
        switch id {
        case "rug.cloud":
            for (dx, dy, s) in [(-0.6, 0.1, 0.55), (0, -0.2, 0.7), (0.6, 0.1, 0.55), (-0.25, 0.3, 0.6), (0.3, 0.3, 0.6)] {
                ctx.fill(Path(ellipseIn: CGRect(x: cx + rw * dx - rw * s, y: cy + rh * dy - rh * s, width: rw * s * 2, height: rh * s * 2)),
                         with: .color(p.base.color))
            }
        case "rug.stripes":
            var c = ctx
            c.clip(to: oval)
            c.fill(oval, with: .color(p.base.color))
            var x = cx - rw
            while x < cx + rw { c.fill(Path(CGRect(x: x, y: cy - rh, width: 12, height: rh * 2)), with: .color(p.accent.color)); x += 24 }
        case "rug.persian":
            let r = CGRect(x: cx - rw, y: cy - rh, width: rw * 2, height: rh * 2)
            ctx.fill(Path(roundedRect: r, cornerRadius: 4), with: .color(p.base.color))
            ctx.stroke(Path(roundedRect: r.insetBy(dx: 6, dy: 5), cornerRadius: 3), with: .color(p.accent.color), lineWidth: 3)
            ctx.stroke(Path(ellipseIn: r.insetBy(dx: rw * 0.6, dy: rh * 0.35)), with: .color(p.accent.color), lineWidth: 2)
        default:
            ctx.fill(oval, with: .color(p.base.color))
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - rw * 0.8, y: cy - rh * 0.75, width: rw * 1.6, height: rh * 1.5)),
                       with: .color(p.accent.color), lineWidth: 2)
        }
    }
}

extension RoomScene where Roommate == EmptyView, Bubble == EmptyView {
    /// ห้องที่ไม่มีเพื่อนร่วมห้อง (ใช้เป็นพื้นหลังหน้านาฬิกา)
    init(room: RoomState, date: Date, animated: Bool = true,
         editing: Bool = false, selected: RoomSlot? = nil, onSelect: @escaping (RoomSlot) -> Void = { _ in }) {
        self.init(room: room, date: date, animated: animated, editing: editing, selected: selected, onSelect: onSelect,
                  roommate: { EmptyView() }, bubble: { EmptyView() })
    }
}

/// ตำแหน่งของแต่ละช่องในห้อง (สัดส่วน 0...1 ของกว้าง/สูง) ใช้ทั้งวาดกรอบในโหมดแต่งและรับคลิก
enum RoomLayout {
    /// ลำดับการวาดกรอบ: ช่องใหญ่ก่อน ช่องเล็กทับข้างบน (คลิกโดนช่องเล็กก่อน)
    static let editOrder: [RoomSlot] = [.wall, .floor, .rug, .view, .curtain, .leftFurniture, .rightFurniture, .wallDecor, .lamp, .sill]

    static func frames(_ slot: RoomSlot) -> [CGRect] {
        switch slot {
        case .wall: return [CGRect(x: 0.005, y: 0.005, width: 0.99, height: 0.705)]
        case .floor: return [CGRect(x: 0.005, y: 0.725, width: 0.99, height: 0.27)]
        case .view: return [CGRect(x: 0.3, y: 0.1, width: 0.36, height: 0.46)]
        case .curtain: return [CGRect(x: 0.245, y: 0.065, width: 0.075, height: 0.55), CGRect(x: 0.64, y: 0.065, width: 0.075, height: 0.55)]
        case .sill: return [CGRect(x: 0.545, y: 0.455, width: 0.09, height: 0.12)]
        case .wallDecor: return [CGRect(x: 0.065, y: 0.25, width: 0.13, height: 0.19)]
        case .lamp: return [CGRect(x: 0.155, y: 0.02, width: 0.09, height: 0.17)]
        case .leftFurniture: return [CGRect(x: 0.015, y: 0.62, width: 0.2, height: 0.3)]
        case .rightFurniture: return [CGRect(x: 0.785, y: 0.62, width: 0.2, height: 0.3)]
        case .rug: return [CGRect(x: 0.28, y: 0.79, width: 0.44, height: 0.17)]
        }
    }
}

/// กรอบเส้นประของช่องหนึ่งในโหมดแต่ง พร้อมป้ายชื่อ
struct SlotFrame: View {
    let title: String
    let empty: Bool
    let selected: Bool
    var showLabel = true
    var compact = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        ZStack(alignment: .topLeading) {
            shape.fill(Color.accentColor.opacity(selected ? 0.22 : 0.04))
            shape.strokeBorder(Color.black.opacity(0.35), style: StrokeStyle(lineWidth: selected ? 3.5 : 2.5, dash: [6, 4]))
            shape.strokeBorder(selected ? Color.accentColor : Color.white,
                               style: StrokeStyle(lineWidth: selected ? 2 : 1.3, dash: [6, 4]))
            if showLabel {
                Text(empty ? "\(title) · ว่าง" : title)
                    .font(.system(size: compact ? 9 : 11, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Capsule().fill(selected ? Color.accentColor : Color.black.opacity(0.6)))
                    .foregroundStyle(.white)
                    .padding(4)
            }
        }
    }
}

/// ผ้าม่านผูกรวบ
struct CurtainShape: Shape {
    let flip: Bool
    func path(in r: CGRect) -> Path {
        var p = Path()
        let tie = r.height * 0.62
        p.move(to: CGPoint(x: 0, y: 0))
        p.addLine(to: CGPoint(x: r.width, y: 0))
        p.addQuadCurve(to: CGPoint(x: r.width * 0.45, y: tie), control: CGPoint(x: r.width * 0.55, y: tie * 0.6))
        p.addQuadCurve(to: CGPoint(x: r.width * 0.85, y: r.height), control: CGPoint(x: r.width * 0.4, y: tie + r.height * 0.15))
        p.addLine(to: CGPoint(x: 0, y: r.height))
        p.closeSubpath()
        // แผงซ้ายรวบไปทางซ้าย แผงขวากลับด้าน
        if !flip { return p }
        return p.applying(CGAffineTransform(scaleX: -1, y: 1).translatedBy(x: -r.width, y: 0))
    }
}

/// ไฟประดับห้อยตามขอบบนหน้าต่าง
struct FairyLights: View {
    var animated = true
    var body: some View {
        if animated {
            TimelineView(.periodic(from: .now, by: 0.6)) { tl in lights(Int(tl.date.timeIntervalSinceReferenceDate / 0.6)) }
        } else {
            lights(0)
        }
    }

    private func lights(_ tick: Int) -> some View {
        Canvas { ctx, size in
            let n = 16
            var wire = Path()
            func y(_ x: Double) -> Double { size.height * 0.2 + sin(x / size.width * .pi * 3).magnitude * size.height * 0.5 }
            wire.move(to: CGPoint(x: 0, y: y(0)))
            for i in 1...60 { let x = size.width * Double(i) / 60; wire.addLine(to: CGPoint(x: x, y: y(x))) }
            ctx.stroke(wire, with: .color(.black.opacity(0.4)), lineWidth: 1)
            let colors: [Color] = [.yellow, .pink, .cyan, .orange, .green]
            for i in 0..<n {
                let x = size.width * (Double(i) + 0.5) / Double(n)
                let on = (i + tick) % 3 != 0
                let c = colors[i % colors.count]
                ctx.fill(Path(ellipseIn: CGRect(x: x - 6, y: y(x) - 1, width: 12, height: 12)), with: .color(c.opacity(on ? 0.35 : 0.1)))
                ctx.fill(Path(ellipseIn: CGRect(x: x - 3, y: y(x) + 2, width: 6, height: 7)), with: .color(c.opacity(on ? 1 : 0.4)))
            }
        }
    }
}
