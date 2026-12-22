// RoomScene — วาดห้อง: ผนัง พื้น หน้าต่าง (วิว) ผ้าม่าน ไฟ ของแต่ง เฟอร์นิเจอร์ และตำแหน่งยืนของเพื่อนร่วมห้อง

import SwiftUI
import SitCore

struct RoomScene<Roommate: View, Bubble: View>: View {
    let room: RoomState
    var date: Date
    var animated = true
    /// โหมดแต่งห้อง: วาดกรอบเส้นประทุกช่อง แล้วส่งช่องที่คลิกออกไป
    var editing = false
    var selected: RoomSlot? = nil
    var onSelect: (RoomSlot) -> Void = { _ in }
    /// คลิกของที่เปลี่ยนสถานะได้ (ม่าน ไฟ หน้าต่าง โคมไฟ) นอกโหมดแต่ง
    var onToggle: (RoomToggle) -> Void = { _ in }
    @ViewBuilder var roommate: () -> Roommate
    @ViewBuilder var bubble: () -> Bubble

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let L = RoomLayout(size: geo.size)
            let win = L.rect(RoomLayout.window)
            let night = Sky.at(Sky.hour(of: date)).night
            let view = room.viewID
            let indoorNight = view == "view.space" || view == "view.aurora" ? max(night, 0.7) : night
            let ceilingLit = room.equipped(.ceiling) != nil && room.ceilingLightOn
            let lampLit = room.hasFloorLamp && room.floorLampOn
            // แสงในห้อง: ไฟเพดาน 1, โคมตั้งพื้นอย่างเดียว 0.6, ไม่มีไฟเลย 0
            let light = ceilingLit ? 1.0 : (lampLit ? 0.6 : 0.0)

            ZStack(alignment: .topLeading) {
                Canvas { ctx, size in
                    paintWall(ctx, CGRect(x: 0, y: 0, width: size.width, height: L.floorTop))
                    paintFloor(ctx, CGRect(x: 0, y: L.floorTop, width: size.width, height: size.height - L.floorTop))
                    if let rug = room.equipped(.rug) { paintRug(ctx, rug.id, in: L.rect(RoomLayout.frame(.rug))) }
                }

                windowFrame(win, h: h)
                if let p = shown(.windowPlant, L) { hanging(p, in: L.rect(RoomLayout.frame(.windowPlant))) }
                if let c = shown(.curtain, L) { curtains(c.id, win: win, h: h) }
                if let s = shown(.sill, L) {
                    item(s, size: h * 0.085).position(x: win.maxX - win.width * 0.2, y: win.maxY - h * 0.041)
                }
                if let lamp = shown(.ceiling, L) { lampView(lamp, win: win, in: L.rect(RoomLayout.frame(.ceiling)), w: w, h: h) }
                if let d = shown(.wallLeft, L) { wallItem(d, in: L.rect(RoomLayout.frame(.wallLeft))) }
                if let d = shown(.wallRight, L) { wallItem(d, in: L.rect(RoomLayout.frame(.wallRight))) }
                if let s = shown(.shelf, L) { furniture(s, in: L.rect(RoomLayout.frame(.shelf))) }
                if let i = shown(.bigLeft, L) { furniture(i, in: L.rect(RoomLayout.frame(.bigLeft))) }
                if let i = shown(.bigRight, L) { furniture(i, in: L.rect(RoomLayout.frame(.bigRight))) }
                if let i = shown(.cornerLeft, L) { cornerItem(i, in: L.rect(RoomLayout.frame(.cornerLeft))) }
                if let i = shown(.cornerRight, L) { cornerItem(i, in: L.rect(RoomLayout.frame(.cornerRight))) }
                if let t = shown(.table, L) { furniture(t, in: L.rect(RoomLayout.frame(.table))) }

                // กลางคืนห้องมืดลง: ไฟเพดานเปิดมืดนิดเดียว โคมไฟอย่างเดียวมืดกลางๆ ปิดไฟหมดมืดมาก
                Rectangle().fill(Color(red: 0.03, green: 0.04, blue: 0.12).opacity(indoorNight * (0.5 - 0.34 * light)))
                    .allowsHitTesting(false)
                if ceilingLit && indoorNight > 0.3 {
                    RadialGradient(colors: [Color(red: 1, green: 0.8, blue: 0.5).opacity(0.25 * indoorNight), .clear],
                                   center: UnitPoint(x: 0.5, y: 0.3), startRadius: 0, endRadius: w * 0.6)
                        .allowsHitTesting(false)
                }
                if lampLit { lampGlows(L, strength: 0.18 + 0.3 * indoorNight) }

                if !editing { toggleZones(L, win: win, h: h) }

                roommate()
                    .frame(width: h * 0.42, height: h * 0.62)
                    .position(x: w * 0.33, y: h * 0.69)
                bubble()
                    .frame(width: w * 0.34, alignment: .leading)
                    .position(x: w * 0.41 + w * 0.17, y: h * 0.38)

                if editing { editFrames(L) }
            }
            .frame(width: w, height: h)
        }
    }

    /// ของในช่องนั้น ถ้าช่องนั้นโชว์ได้ที่ขนาดนี้
    private func shown(_ slot: RoomSlot, _ L: RoomLayout) -> RoomItem? {
        L.isVisible(slot) ? room.equipped(slot) : nil
    }

    // MARK: โหมดแต่ง

    private func editFrames(_ L: RoomLayout) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(RoomLayout.editOrder.filter(L.isVisible), id: \.self) { slot in
                ForEach(Array(RoomLayout.frames(slot).enumerated()), id: \.offset) { i, f in
                    let r = L.rect(f)
                    SlotFrame(title: slot.title, empty: room.equipped(slot) == nil, selected: selected == slot,
                              showLabel: i == 0, labelAtBottom: RoomLayout.labelAtBottom.contains(slot), compact: L.compact)
                        .frame(width: r.width, height: r.height)
                        .contentShape(Rectangle())
                        .onTapGesture { onSelect(slot) }
                        .position(x: r.midX, y: r.midY)
                }
            }
        }
        .frame(width: L.size.width, height: L.size.height)
    }

    // MARK: ชิ้นส่วน

    private func item(_ i: RoomItem, size: CGFloat) -> some View {
        Text(i.emoji ?? "✨").font(.system(size: size)).shadow(color: .black.opacity(0.18), radius: 3, y: 3)
    }

    /// ของแขวนผนัง: กลางกรอบ
    private func wallItem(_ i: RoomItem, in r: CGRect) -> some View {
        item(i, size: min(r.height * 0.78, r.width * 0.9)).position(x: r.midX, y: r.midY)
    }

    /// ของตั้งพื้น: ฐานอยู่ล่างกรอบ
    private func floorItem(_ i: RoomItem, in r: CGRect) -> some View {
        let size = min(r.height * 0.78, r.width * 0.95)
        return item(i, size: size).position(x: r.midX, y: r.maxY - size * 0.55)
    }

    @ViewBuilder
    private func cornerItem(_ i: RoomItem, in r: CGRect) -> some View {
        if i.isFloorLamp {
            FloorLamp(paper: i.id == "floorlamp.paper", on: room.floorLampOn)
                .frame(width: r.width, height: r.height)
                .position(x: r.midX, y: r.midY)
        } else {
            floorItem(i, in: r)
        }
    }

    /// แสงอุ่นรอบโคมไฟตั้งพื้นที่เปิดอยู่
    private func lampGlows(_ L: RoomLayout, strength: Double) -> some View {
        ZStack {
            ForEach([RoomSlot.cornerLeft, .cornerRight], id: \.self) { slot in
                if L.isVisible(slot), room.equipped(slot)?.isFloorLamp == true {
                    let r = L.rect(RoomLayout.frame(slot))
                    RadialGradient(colors: [Color(red: 1, green: 0.82, blue: 0.5).opacity(strength), .clear],
                                   center: .center, startRadius: 0, endRadius: r.height * 1.3)
                        .frame(width: r.height * 2.6, height: r.height * 2.6)
                        .position(x: r.midX, y: r.minY + r.height * 0.18)
                }
            }
        }
        .frame(width: L.size.width, height: L.size.height)
        .allowsHitTesting(false)
    }

    /// พื้นที่คลิกบนม่าน ไฟ หน้าต่าง โคมไฟ (ไม่มีหน้าตา แค่รับคลิก)
    private func toggleZones(_ L: RoomLayout, win: CGRect, h: CGFloat) -> some View {
        let zone = { (r: CGRect, t: RoomToggle, tip: String) -> AnyView in
            AnyView(Color.clear.contentShape(Rectangle())
                .frame(width: r.width, height: r.height)
                .onTapGesture { withAnimation(.spring(duration: 0.5)) { onToggle(t) } }
                .help(tip)
                .position(x: r.midX, y: r.midY))
        }
        return ZStack(alignment: .topLeading) {
            // หน้าต่าง: กลางกระจก (ม่านอยู่ข้างๆ คลิกแยกได้)
            if room.curtain != .closed {
                zone(win.insetBy(dx: win.width * 0.22, dy: win.height * 0.1), .window,
                     room.windowOpen ? "ปิดหน้าต่าง" : "เปิดหน้าต่าง")
            }
            if L.isVisible(.curtain), room.equipped(.curtain) != nil {
                let tip = ["open": "รูดม่านปิดครึ่ง", "half": "ปิดม่าน", "closed": "เปิดม่าน"][room.curtain.rawValue] ?? ""
                ForEach(Array(curtainRects(win: win, h: h).enumerated()), id: \.offset) { _, r in zone(r, .curtain, tip) }
            }
            if L.isVisible(.ceiling), room.equipped(.ceiling) != nil {
                zone(L.rect(RoomLayout.frame(.ceiling)), .ceilingLight, room.ceilingLightOn ? "ปิดไฟ" : "เปิดไฟ")
            }
            ForEach([RoomSlot.cornerLeft, .cornerRight], id: \.self) { slot in
                if L.isVisible(slot), room.equipped(slot)?.isFloorLamp == true {
                    zone(L.rect(RoomLayout.frame(slot)), .floorLamp, room.floorLampOn ? "ปิดโคมไฟ" : "เปิดโคมไฟ")
                }
            }
        }
        .frame(width: L.size.width, height: L.size.height)
    }

    /// กรอบผ้าม่านแต่ละข้างตามสถานะ เปิด (รวบข้าง) ปิดครึ่ง ปิด (บังทั้งหน้าต่าง)
    private func curtainRects(win: CGRect, h: CGFloat) -> [CGRect] {
        if curtainDesign == "blind" {
            let f: CGFloat = room.curtain == .open ? 0.1 : (room.curtain == .half ? 0.5 : 1.0)
            return [CGRect(x: win.minX - 4, y: win.minY - h * 0.01, width: win.width + 8, height: win.height * f + h * 0.01)]
        }
        if curtainDesign == "cafe" {
            // ม่านคาเฟ่: ราวกลางหน้าต่าง บังครึ่งล่าง
            let cw = win.width * 0.16, top = win.minY + win.height * 0.42, ch = win.height * 0.62
            let width: CGFloat = room.curtain == .open ? cw : (room.curtain == .half ? cw * 0.6 + win.width * 0.27 : cw * 0.3 + win.width * 0.52)
            return [CGRect(x: win.minX - cw * 0.3, y: top, width: width, height: ch),
                    CGRect(x: win.maxX + cw * 0.3 - width, y: top, width: width, height: ch)]
        }
        let cw = win.width * 0.2, ch = win.height * 1.18
        let width: CGFloat
        switch room.curtain {
        case .open: width = cw
        case .half: width = cw * 0.7 + win.width * 0.27
        case .closed: width = cw * 0.7 + win.width * 0.52
        }
        let top = win.minY - h * 0.03
        let outerL = win.minX - cw * 0.7, outerR = win.maxX + cw * 0.7
        return [CGRect(x: outerL, y: top, width: width, height: ch),
                CGRect(x: outerR - width, y: top, width: width, height: ch)]
    }

    /// กระถางแขวนจากขอบบนหน้าต่าง
    private func hanging(_ i: RoomItem, in r: CGRect) -> some View {
        VStack(spacing: 0) {
            Rectangle().fill(Color.black.opacity(0.4)).frame(width: 1, height: r.height * 0.35)
            item(i, size: r.height * 0.5)
        }
        .frame(width: r.width, height: r.height, alignment: .top)
        .position(x: r.midX, y: r.midY)
    }

    /// ชั้นวางติดผนัง: แผ่นไม้ + ของบนชั้น
    /// เฟอร์นิเจอร์วาดเอง (ของเก่าที่ยังไม่มีแบบวาด ใช้อีโมจิ)
    @ViewBuilder
    private func furniture(_ i: RoomItem, in r: CGRect) -> some View {
        if let design = i.design {
            FurnitureArt(design: design, topper: i.emoji)
                .frame(width: r.width, height: r.height)
                .position(x: r.midX, y: r.midY)
        } else {
            floorItem(i, in: r)
        }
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
            if room.windowOpen {
                // บานขวาเปิดแง้มออกไปข้างนอก
                Rectangle().strokeBorder(frameColor, lineWidth: t * 0.7)
                    .background(Color.white.opacity(0.12))
                    .frame(width: win.width / 2, height: win.height)
                    .rotation3DEffect(.degrees(58), axis: (x: 0, y: 1, z: 0), anchor: .trailing, perspective: 0.4)
                    .offset(x: win.width / 4)
            }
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

    @ViewBuilder
    private func curtains(_ id: String, win: CGRect, h: CGFloat) -> some View {
        if curtainDesign == "blind" { blind(id, win: win, h: h) } else { drapes(id, win: win, h: h) }
    }

    private var curtainDesign: String { room.equipped(.curtain)?.design ?? "drape" }

    /// มู่ลี่ม้วน: ลงมาตามสถานะ เปิด (ม้วนเก็บ) ครึ่ง ปิด
    private func blind(_ id: String, win: CGRect, h: CGFloat) -> some View {
        let c = RoomPalette.curtain(id)
        let r = curtainRects(win: win, h: h)[0]
        return ZStack(alignment: .top) {
            Rectangle().fill(c.color)
                .overlay(VStack(spacing: max(3, r.height / 14)) {
                    ForEach(0..<14, id: \.self) { _ in Rectangle().fill(Color.black.opacity(0.08)).frame(height: 1) }
                }, alignment: .top)
                .frame(width: r.width, height: r.height)
                .overlay(alignment: .bottom) {
                    Capsule().fill(c.mix(RGB(0, 0, 0), 0.3).color).frame(width: r.width, height: max(4, h * 0.012))
                }
            Capsule().fill(Color(red: 0.35, green: 0.25, blue: 0.18)).frame(width: r.width + 10, height: max(6, h * 0.018))
        }
        .shadow(color: .black.opacity(0.12), radius: 3, y: 2)
        .modifier(Sway(on: room.windowOpen, animated: animated, flip: false))
        .position(x: r.midX, y: r.minY + r.height / 2)
    }

    private func drapes(_ id: String, win: CGRect, h: CGFloat) -> some View {
        let c = RoomPalette.curtain(id)
        let sheer = curtainDesign == "sheer"
        let vines = curtainDesign == "vines"
        let cw = win.width * 0.2
        let rects = curtainRects(win: win, h: h)
        let gathered: Double = room.curtain == .open ? 1 : (room.curtain == .half ? 0.45 : 0)
        let panel = { (flip: Bool, r: CGRect) -> AnyView in
            AnyView(
                ZStack(alignment: .top) {
                    CurtainShape(flip: flip, gathered: gathered)
                        .fill(LinearGradient(colors: (0..<6).flatMap { i in
                            [c.color, c.mix(RGB(0, 0, 0), i % 2 == 0 ? 0.12 : 0.04).color]
                        }, startPoint: .leading, endPoint: .trailing))
                        .opacity(sheer ? 0.55 : 1)
                    if vines {
                        VStack(spacing: r.height * 0.12) { ForEach(0..<6, id: \.self) { _ in Text("🌿").font(.system(size: cw * 0.35)) } }
                            .padding(.top, 6)
                    }
                }
                .frame(width: r.width, height: r.height)
                .modifier(Sway(on: room.windowOpen, animated: animated, flip: flip))
                .position(x: r.midX, y: r.midY)
            )
        }
        return ZStack(alignment: .topLeading) {
            // ราวม่าน
            Capsule().fill(Color(red: 0.35, green: 0.25, blue: 0.18))
                .frame(width: rects[1].maxX - rects[0].minX + cw * 0.2, height: max(4, h * 0.012))
                .position(x: win.midX, y: rects[0].minY)
            panel(false, rects[0])
            panel(true, rects[1])
        }
    }

    @ViewBuilder
    private func lampView(_ lamp: RoomItem, win: CGRect, in r: CGRect, w: CGFloat, h: CGFloat) -> some View {
        if lamp.id == "lamp.fairy" {
            FairyLights(animated: animated && room.ceilingLightOn, on: room.ceilingLightOn)
                .frame(width: win.width + w * 0.08, height: h * 0.07)
                .position(x: win.midX, y: win.minY - h * 0.005)
        } else {
            VStack(spacing: 0) {
                Rectangle().fill(Color.black.opacity(0.45)).frame(width: 1.5, height: r.height * 0.55)
                Text(lamp.emoji ?? "💡").font(.system(size: r.height * 0.36))
                    .saturation(room.ceilingLightOn ? 1 : 0).opacity(room.ceilingLightOn ? 1 : 0.6)
                    .background(Circle().fill(Color(red: 1, green: 0.85, blue: 0.5).opacity(room.ceilingLightOn ? 0.35 : 0))
                        .blur(radius: r.height * 0.1).scaleEffect(1.4))
            }
            .frame(width: r.width, height: r.height, alignment: .top)
            .position(x: r.midX, y: r.midY)
        }
    }

    // MARK: ลวดลาย (Canvas)

    private func paintWall(_ ctx: GraphicsContext, _ r: CGRect) {
        let p = RoomPalette.wall(room.equipped(.wall)?.id)
        ctx.fill(Path(r), with: .color(p.base.color))
        switch p.pattern {
        case .stripes:
            var x = 0.0
            while x < r.width { ctx.fill(Path(CGRect(x: x, y: 0, width: 14, height: r.height)), with: .color(p.accent.color.opacity(0.6))); x += 40 }
        case .wood:
            var x = 0.0
            while x < r.width { ctx.fill(Path(CGRect(x: x, y: 0, width: 1.5, height: r.height)), with: .color(p.accent.color)); x += 26 }
        case .brick:
            let bh = 16.0, bw = 40.0
            var row = 0
            var y = 0.0
            while y < r.height {
                ctx.fill(Path(CGRect(x: 0, y: y, width: r.width, height: 2)), with: .color(p.accent.color))
                var x = row % 2 == 0 ? 0.0 : -bw / 2
                while x < r.width { ctx.fill(Path(CGRect(x: x, y: y, width: 2, height: bh)), with: .color(p.accent.color)); x += bw }
                y += bh; row += 1
            }
        case .stars:
            for i in 0..<40 {
                let x = rnd(i, 200) * r.width, y = rnd(i, 201) * r.height
                ctx.draw(Text("✦").font(.system(size: 6 + 6 * rnd(i, 202))).foregroundColor(p.accent.color.opacity(0.7)), at: CGPoint(x: x, y: y))
            }
        case .grid: // โชจิ / ไม้ครึ่งปูน
            let cell = 46.0
            var x = 0.0
            while x < r.width { ctx.fill(Path(CGRect(x: x, y: 0, width: 3, height: r.height)), with: .color(p.accent.color)); x += cell }
            var y = 0.0
            while y < r.height { ctx.fill(Path(CGRect(x: 0, y: y, width: r.width, height: 3)), with: .color(p.accent.color)); y += cell * 1.4 }
        case .dots: // ลายดอกเล็กๆ
            let gap = 34.0
            var row = 0, y = 14.0
            while y < r.height {
                var x = row % 2 == 0 ? 10.0 : 10 + gap / 2
                while x < r.width {
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 3, y: y - 3, width: 6, height: 6)), with: .color(p.accent.color.opacity(0.7)))
                    x += gap
                }
                y += gap * 0.8; row += 1
            }
        case .tiles: // กระเบื้องลายครึ่งล่างของผนัง
            let s = 22.0, top = r.height * 0.55
            var y = top, row = 0
            while y < r.maxY {
                var x = 0.0, col = 0
                while x < r.width {
                    let tile = CGRect(x: x + 1, y: y + 1, width: s - 2, height: s - 2)
                    ctx.fill(Path(tile), with: .color(p.accent.color.opacity((row + col) % 2 == 0 ? 0.75 : 0.35)))
                    ctx.fill(Path(ellipseIn: tile.insetBy(dx: 6, dy: 6)), with: .color(p.base.color.opacity(0.8)))
                    x += s; col += 1
                }
                y += s; row += 1
            }
        case .wainscot: // ผนังบัวครึ่งล่าง
            let top = r.height * 0.62
            ctx.fill(Path(CGRect(x: 0, y: top, width: r.width, height: r.height - top)), with: .color(p.accent.color.opacity(0.55)))
            ctx.fill(Path(CGRect(x: 0, y: top, width: r.width, height: 4)), with: .color(Color.white.opacity(0.6)))
            var x = 18.0
            while x < r.width - 60 {
                ctx.stroke(Path(roundedRect: CGRect(x: x, y: top + 14, width: 60, height: r.height - top - 30), cornerRadius: 2),
                           with: .color(Color.white.opacity(0.35)), lineWidth: 1.5)
                x += 80
            }
        case .plain:
            break
        }
        // บัวผนัง
        ctx.fill(Path(CGRect(x: 0, y: r.maxY - 8, width: r.width, height: 8)), with: .color(Color.white.opacity(0.75)))
        ctx.fill(Path(CGRect(x: 0, y: r.maxY - 1, width: r.width, height: 1)), with: .color(Color.black.opacity(0.15)))
    }

    private func paintFloor(_ ctx: GraphicsContext, _ r: CGRect) {
        let p = RoomPalette.floor(room.equipped(.floor)?.id)
        ctx.fill(Path(r), with: .color(p.base.color))
        switch p.pattern {
        case .tiles:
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
        case .carpet:
            break
        case .tatami:
            var x = 0.0
            while x < r.width {
                ctx.stroke(Path(CGRect(x: x, y: r.minY + 3, width: 110, height: r.height - 6)), with: .color(p.accent.color), lineWidth: 3)
                x += 110
            }
        case .marble:
            for i in 0..<8 {
                var path = Path()
                let x0 = rnd(i, 210) * r.width
                path.move(to: CGPoint(x: x0, y: r.minY))
                path.addCurve(to: CGPoint(x: x0 + 80, y: r.maxY), control1: CGPoint(x: x0 + 40, y: r.minY + 20), control2: CGPoint(x: x0 - 10, y: r.maxY - 20))
                ctx.stroke(path, with: .color(p.accent.color.opacity(0.6)), lineWidth: 0.8)
            }
        case .herringbone: // ปาร์เกต์ก้างปลา
            let bw = 30.0, bh = 10.0
            var y = r.minY, row = 0
            while y < r.maxY {
                var x = row % 2 == 0 ? 0.0 : -bw / 2
                while x < r.width {
                    var path = Path()
                    path.move(to: CGPoint(x: x, y: y + bh)); path.addLine(to: CGPoint(x: x + bw / 2, y: y))
                    path.addLine(to: CGPoint(x: x + bw, y: y + bh))
                    ctx.stroke(path, with: .color(p.accent.color), lineWidth: 1)
                    x += bw
                }
                y += bh; row += 1
            }
        case .planks:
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

    private func paintRug(_ ctx: GraphicsContext, _ id: String, in box: CGRect) {
        let p = RoomPalette.rug(id)
        let design = RoomCatalog.item(id)?.design ?? "oval"
        let cx = box.midX, cy = box.midY
        let rw = box.width / 2, rh = box.height / 2
        let oval = Path(ellipseIn: CGRect(x: cx - rw, y: cy - rh, width: rw * 2, height: rh * 2))
        switch design {
        case "checker":
            let r = CGRect(x: cx - rw, y: cy - rh, width: rw * 2, height: rh * 2)
            var c = ctx
            c.clip(to: Path(roundedRect: r, cornerRadius: 6))
            c.fill(Path(r), with: .color(p.base.color))
            let s = rh * 0.5
            var y = r.minY, row = 0
            while y < r.maxY {
                var x = r.minX, col = 0
                while x < r.maxX {
                    if (row + col) % 2 == 0 { c.fill(Path(CGRect(x: x, y: y, width: s * 1.6, height: s)), with: .color(p.accent.color)) }
                    x += s * 1.6; col += 1
                }
                y += s; row += 1
            }
        case "cloud":
            for (dx, dy, s) in [(-0.6, 0.1, 0.55), (0, -0.2, 0.7), (0.6, 0.1, 0.55), (-0.25, 0.3, 0.6), (0.3, 0.3, 0.6)] {
                ctx.fill(Path(ellipseIn: CGRect(x: cx + rw * dx - rw * s, y: cy + rh * dy - rh * s, width: rw * s * 2, height: rh * s * 2)),
                         with: .color(p.base.color))
            }
        case "stripes":
            var c = ctx
            c.clip(to: oval)
            c.fill(oval, with: .color(p.base.color))
            var x = cx - rw
            while x < cx + rw { c.fill(Path(CGRect(x: x, y: cy - rh, width: 12, height: rh * 2)), with: .color(p.accent.color)); x += 24 }
        case "persian":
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
         editing: Bool = false, selected: RoomSlot? = nil, onSelect: @escaping (RoomSlot) -> Void = { _ in },
         onToggle: @escaping (RoomToggle) -> Void = { _ in }) {
        self.init(room: room, date: date, animated: animated, editing: editing, selected: selected, onSelect: onSelect,
                  onToggle: onToggle,
                  roommate: { EmptyView() }, bubble: { EmptyView() })
    }
}

/// ตำแหน่งของแต่ละช่องในห้อง (สัดส่วน 0...1 ของกว้าง/สูง) ใช้ทั้งวาดของ วาดกรอบในโหมดแต่ง และรับคลิก
/// หน้าต่างอยู่กลาง มุมขวาบนเว้นไว้ให้การ์ดนาฬิกา
struct RoomLayout {
    let size: CGSize

    /// หน้าต่างเล็ก: ซ่อนช่องที่สำคัญน้อยก่อน ของจะได้ไม่ซ้อนกัน
    var compact: Bool { size.width < 560 || size.height < 340 }
    var floorTop: CGFloat { size.height * 0.72 }

    func isVisible(_ slot: RoomSlot) -> Bool { slot.priority < (compact ? 3 : 4) }
    func rect(_ f: CGRect) -> CGRect {
        CGRect(x: f.minX * size.width, y: f.minY * size.height, width: f.width * size.width, height: f.height * size.height)
    }

    static let window = CGRect(x: 0.3, y: 0.1, width: 0.36, height: 0.46)

    /// ลำดับการวาดกรอบ: ช่องใหญ่ก่อน ช่องเล็กทับข้างบน (คลิกโดนช่องเล็กก่อน)
    static let editOrder: [RoomSlot] = [.wall, .floor, .rug, .view, .curtain, .bigLeft, .bigRight, .table,
                                        .cornerLeft, .cornerRight, .shelf, .wallLeft, .wallRight, .ceiling, .windowPlant, .sill]

    /// ช่องที่ป้ายชื่ออยู่ล่างกรอบ เพราะด้านบนโดนปุ่มมุมซ้ายบนหรือป้ายกระถางแขวนทับ
    static let labelAtBottom: Set<RoomSlot> = [.ceiling, .curtain, .view]

    static func frame(_ slot: RoomSlot) -> CGRect { frames(slot)[0] }

    static func frames(_ slot: RoomSlot) -> [CGRect] {
        switch slot {
        // หน้าต่าง
        case .view: return [window]
        case .curtain: return [CGRect(x: 0.245, y: 0.065, width: 0.075, height: 0.55), CGRect(x: 0.64, y: 0.065, width: 0.075, height: 0.55)]
        case .sill: return [CGRect(x: 0.545, y: 0.455, width: 0.09, height: 0.12)]
        case .windowPlant: return [CGRect(x: 0.33, y: 0.115, width: 0.075, height: 0.2)]
        // ผนัง
        case .wall: return [CGRect(x: 0.005, y: 0.005, width: 0.99, height: 0.705)]
        case .ceiling: return [CGRect(x: 0.15, y: 0.0, width: 0.08, height: 0.25)]
        case .wallLeft: return [CGRect(x: 0.03, y: 0.28, width: 0.12, height: 0.19)]
        case .shelf: return [CGRect(x: 0.03, y: 0.48, width: 0.19, height: 0.1)]
        case .wallRight: return [CGRect(x: 0.75, y: 0.44, width: 0.11, height: 0.13)]
        // พื้น
        case .floor: return [CGRect(x: 0.005, y: 0.725, width: 0.99, height: 0.27)]
        case .rug: return [CGRect(x: 0.28, y: 0.79, width: 0.44, height: 0.17)]
        case .bigLeft: return [CGRect(x: 0.015, y: 0.59, width: 0.21, height: 0.33)]
        case .bigRight: return [CGRect(x: 0.775, y: 0.59, width: 0.21, height: 0.33)]
        case .cornerLeft: return [CGRect(x: 0.235, y: 0.64, width: 0.08, height: 0.24)]
        case .cornerRight: return [CGRect(x: 0.685, y: 0.64, width: 0.08, height: 0.24)]
        case .table: return [CGRect(x: 0.4, y: 0.72, width: 0.2, height: 0.18)]
        }
    }
}

/// กรอบเส้นประของช่องหนึ่งในโหมดแต่ง พร้อมป้ายชื่อ
struct SlotFrame: View {
    let title: String
    let empty: Bool
    let selected: Bool
    var showLabel = true
    var labelAtBottom = false
    var compact = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        ZStack(alignment: labelAtBottom ? .bottomLeading : .topLeading) {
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
    /// 1 = รวบผูกไว้ข้าง, 0 = ปล่อยลงตรง (ม่านปิด)
    var gathered: Double = 1
    var animatableData: Double {
        get { gathered }
        set { gathered = newValue }
    }

    func path(in r: CGRect) -> Path {
        var p = Path()
        let g = gathered
        let tie = r.height * 0.62
        p.move(to: CGPoint(x: 0, y: 0))
        p.addLine(to: CGPoint(x: r.width, y: 0))
        p.addQuadCurve(to: CGPoint(x: r.width * (1 - 0.55 * g), y: tie),
                       control: CGPoint(x: r.width * (1 - 0.45 * g), y: tie * 0.6))
        p.addQuadCurve(to: CGPoint(x: r.width * (1 - 0.15 * g), y: r.height),
                       control: CGPoint(x: r.width * (1 - 0.6 * g), y: tie + r.height * 0.15))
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
    var on = true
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
                let on = self.on && (i + tick) % 3 != 0
                let c = colors[i % colors.count]
                ctx.fill(Path(ellipseIn: CGRect(x: x - 6, y: y(x) - 1, width: 12, height: 12)), with: .color(c.opacity(on ? 0.35 : 0.1)))
                ctx.fill(Path(ellipseIn: CGRect(x: x - 3, y: y(x) + 2, width: 6, height: 7)), with: .color(c.opacity(on ? 1 : 0.4)))
            }
        }
    }
}

/// ม่านพลิ้วตอนเปิดหน้าต่าง (หมุนเล็กน้อยจากราวม่าน)
private struct Sway: ViewModifier {
    let on: Bool
    let animated: Bool
    let flip: Bool

    func body(content: Content) -> some View {
        if on && animated {
            TimelineView(.animation) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                content.rotationEffect(.degrees(sin(t * 1.7 + (flip ? 1.3 : 0)) * 2.2), anchor: .top)
            }
        } else {
            content.rotationEffect(.degrees(on ? (flip ? -1.8 : 1.8) : 0), anchor: .top)
        }
    }
}

/// โคมไฟตั้งพื้น วาดเอง: โค้งโลหะ หรือโคมกระดาษ
struct FloorLamp: View {
    let paper: Bool
    let on: Bool

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let metal = Color(red: 0.25, green: 0.25, blue: 0.28)
            let bulb = on ? Color(red: 1, green: 0.88, blue: 0.55) : Color(red: 0.75, green: 0.73, blue: 0.68)
            // ฐาน
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.25, y: h * 0.94, width: w * 0.5, height: h * 0.05)), with: .color(metal))
            if paper {
                ctx.fill(Path(CGRect(x: w * 0.47, y: h * 0.4, width: w * 0.06, height: h * 0.55)), with: .color(metal))
                let shade = Path(roundedRect: CGRect(x: w * 0.18, y: h * 0.06, width: w * 0.64, height: h * 0.38), cornerRadius: w * 0.3)
                ctx.fill(shade, with: .color(on ? Color(red: 1, green: 0.93, blue: 0.78) : Color(red: 0.88, green: 0.86, blue: 0.8)))
                for i in 1..<5 {
                    let y = h * 0.06 + h * 0.38 * Double(i) / 5
                    ctx.stroke(Path { $0.move(to: CGPoint(x: w * 0.2, y: y)); $0.addLine(to: CGPoint(x: w * 0.8, y: y)) },
                               with: .color(.black.opacity(0.12)), lineWidth: 1)
                }
            } else {
                var pole = Path()
                pole.move(to: CGPoint(x: w * 0.4, y: h * 0.95))
                pole.addLine(to: CGPoint(x: w * 0.4, y: h * 0.25))
                pole.addQuadCurve(to: CGPoint(x: w * 0.82, y: h * 0.12), control: CGPoint(x: w * 0.42, y: h * 0.02))
                ctx.stroke(pole, with: .color(metal), lineWidth: max(2, w * 0.05))
                var shade = Path()
                shade.move(to: CGPoint(x: w * 0.62, y: h * 0.2))
                shade.addLine(to: CGPoint(x: w * 1.0, y: h * 0.2))
                shade.addLine(to: CGPoint(x: w * 0.88, y: h * 0.1))
                shade.addLine(to: CGPoint(x: w * 0.74, y: h * 0.1))
                shade.closeSubpath()
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.73, y: h * 0.17, width: w * 0.16, height: w * 0.12)), with: .color(bulb))
                ctx.fill(shade, with: .color(Color(red: 0.9, green: 0.72, blue: 0.35)))
            }
        }
        .shadow(color: .black.opacity(0.2), radius: 3, y: 3)
    }
}
