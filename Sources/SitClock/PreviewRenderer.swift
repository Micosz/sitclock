// PreviewRenderer — เรนเดอร์หน้าจอแต่ละสถานะเป็น PNG (ใช้ทำภาพใน README และตรวจด้วยตา)
// รัน: SitClock.app/Contents/MacOS/SitClock --render-preview <โฟลเดอร์>        ภาพทั้งหมด (ไว้ตรวจด้วยตา)
//      SitClock.app/Contents/MacOS/SitClock --render-preview docs --docs        เฉพาะภาพที่ใช้ใน README

import SwiftUI
import SitCore

@MainActor
enum PreviewRenderer {
    private struct Shot {
        let name: String
        let phase: SitPhase
        var theme = "midnight"
        var style = "minimal"
        var pet: String? = nil
        var remaining: TimeInterval = 17 * 60 + 24
        var controls = false
        var hour = 14
        var minute = 32
        var items: [String] = []
        var size = CGSize(width: 960, height: 580)
        var editing = false
        var slot: RoomSlot? = nil
        var country: String? = nil
        var toggles: [RoomToggle] = []
    }

    /// ภาพที่ใช้ใน README (ชุดเล็ก ไม่ให้ repo ใหญ่เกิน)
    static let docsSet: Set<String> = [
        "full-room", "main-standup", "main-break", "main-night", "edit-picker", "edit-countries",
        "country-th", "country-jp", "country-fr", "country-gr", "country-au", "country-nl",
        "furniture-2", "furniture-3", "toggle-half-open", "toggle-night-lamp",
        "view-fr", "view-nl", "view-tr", "view-sg",
    ]

    static func run(outputDir: String, docsOnly: Bool = false) {
        let dir = URL(fileURLWithPath: outputDir, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let cozy = ["wall.cream", "floor.walnut", "curtain.beige", "left.sofa", "right.plant", "sill.pot",
                    "decor.art", "rug.persian", "lamp.bulb"]
        let full = ["wall.sage", "floor.walnut", "curtain.beige", "sill.cat", "hang.fern", "decor.art", "wallr.photo",
                    "shelf.books", "lamp.bulb", "rug.persian", "left.sofa", "right.desk", "table.tea", "left.chair", "right.plant"]
        var shots = CountryCatalog.all.map { c in
            Shot(name: "country-\(c.id)", phase: .sitting, theme: Theme.countryID, hour: 15, minute: 10,
                 items: ["sill.pot", "left.sofa", "rug.persian", "lamp.bulb", "table.tea"], country: c.id)
        }
        let lit = ["left.sofa", "rug.persian", "lamp.bulb", "table.tea", "floorlamp.arc", "curtain.pink"]
        let L = ["left.sofa", "left.bed", "left.bookcase", "left.piano", "left.beanbag"]
        let R = ["right.desk", "right.wardrobe", "right.tvstand", "right.dresser", "right.armchair"]
        let T = ["table.fruit", "table.tea", "table.vase", "table.games", "table.marble"]
        let S = ["shelf.books", "shelf.plants", "shelf.trophy", "shelf.radio", "shelf.books"]
        let C = ["curtain.beige", "curtain.blind", "curtain.cafe", "curtain.sheer", "curtain.vines"]
        let G = ["rug.persian", "rug.checker", "rug.stripes", "rug.cloud", "rug.pink"]
        shots += (0..<5).map { i in
            Shot(name: "furniture-\(i + 1)", phase: .sitting, hour: 15, minute: 10,
                 items: [L[i], R[i], T[i], S[i], C[i], G[i], "lamp.bulb", "decor.art"])
        }
        shots += [
            Shot(name: "toggle-half-open", phase: .sitting, hour: 15, minute: 10, items: lit, toggles: [.curtain, .window]),
            Shot(name: "toggle-closed", phase: .sitting, hour: 15, minute: 10, items: lit, toggles: [.curtain, .curtain]),
            Shot(name: "toggle-night-on", phase: .sitting, hour: 22, minute: 10, items: lit),
            Shot(name: "toggle-night-lamp", phase: .sitting, hour: 22, minute: 10, items: lit, toggles: [.ceilingLight]),
            Shot(name: "toggle-night-dark", phase: .sitting, hour: 22, minute: 10, items: lit, toggles: [.ceilingLight, .floorLamp]),

            Shot(name: "edit-countries", phase: .sitting, theme: Theme.countryID, editing: true, slot: .view, country: "jp"),
            Shot(name: "full-room", phase: .sitting, items: full),
            Shot(name: "full-room-small", phase: .sitting, items: full, size: CGSize(width: 400, height: 260)),
            Shot(name: "full-room-edit", phase: .sitting, items: full, editing: true),
            Shot(name: "full-room-wide", phase: .sitting, items: full, size: CGSize(width: 1440, height: 900)),
            Shot(name: "main-sitting", phase: .sitting, items: cozy),
            Shot(name: "main-standup", phase: .standUp, pet: "cat", hour: 10, minute: 15,
                 items: ["view.beach", "wall.sky", "curtain.sheer", "left.bed", "right.guitar", "sill.cactus", "rug.stripes", "lamp.fairy"]),
            Shot(name: "main-break", phase: .onBreak, theme: "dusk", style: "gradient", hour: 17, minute: 40,
                 items: ["view.tokyo", "wall.wood", "floor.tatami", "curtain.navy", "left.books", "right.coffee", "lamp.lantern"]),
            Shot(name: "main-night", phase: .sitting, theme: "ocean", style: "neon", pet: "buddy", remaining: 6 * 60 + 40,
                 controls: true, hour: 22, minute: 5, items: ["view.aurora", "wall.navy", "floor.carpet", "left.bed", "lamp.fairy", "decor.moon"]),
            Shot(name: "main-small", phase: .sitting, theme: "paper", style: "bold", items: cozy,
                 size: CGSize(width: 400, height: 260)),
            Shot(name: "main-small-standup", phase: .standUp, items: cozy, size: CGSize(width: 400, height: 260)),
            Shot(name: "edit-mode", phase: .sitting, items: ["wall.sage", "curtain.pink", "right.plant", "rug.cloud"], editing: true),
            Shot(name: "edit-picker", phase: .sitting, items: ["wall.sage", "curtain.pink", "right.plant", "rug.cloud"],
                 editing: true, slot: .bigLeft),
            Shot(name: "edit-small", phase: .sitting, items: cozy, size: CGSize(width: 400, height: 260), editing: true, slot: .wall),
        ]
        for shot in shots where !docsOnly || docsSet.contains(shot.name) { render(shot, into: dir) }
        renderViewStrips(into: dir, only: docsOnly ? docsSet : nil)
    }

    private static func render(_ shot: Shot, into dir: URL) {
        let cal = Calendar(identifier: .gregorian)
        let date = cal.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: shot.hour, minute: shot.minute, second: 8)) ?? Date()
        var room = RoomState()
        room.earn(shot.editing ? 230 : 9999)
        if let c = shot.country { room.chooseCountry(c) }
        for id in shot.items { room.buy(id) }
        for t in shot.toggles { room.toggle(t) }
        if shot.editing { room.earn(120 - room.coins) }   // ให้เห็นทั้งของที่ซื้อได้และเหรียญไม่พอ

        let timer = SitTimer.preview(shot.phase, remaining: shot.remaining, room: room, at: date)
        timer.editingRoom = shot.editing
        timer.editingSlot = shot.slot
        let theme = Theme.card(shot.theme, country: room.country)
        let view = ClockView(forceControls: shot.controls, themeOverride: theme,
                             styleOverride: ClockStyle.named(shot.style),
                             petOverride: shot.pet.map(Pet.named), animated: false)
            .environmentObject(timer)
            .frame(width: shot.size.width, height: shot.size.height)
        write(view, size: shot.size, name: shot.name, into: dir)
    }

    /// วิวของแต่ละประเทศ กลางวัน เย็น กลางคืน เรียงกัน (ไว้ตรวจด้วยตา)
    private static func renderViewStrips(into dir: URL, only: Set<String>?) {
        let cal = Calendar.current
        let base = cal.startOfDay(for: Date())
        for c in CountryCatalog.all where only?.contains("view-\(c.id)") ?? true {
            let strip = HStack(spacing: 8) {
                ForEach([11, 18, 22], id: \.self) { hour in
                    WindowScene(viewID: c.viewID, date: base.addingTimeInterval(Double(hour) * 3600 + 600), animated: false)
                        .frame(width: 320, height: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(8)
            .background(Color(white: 0.15))
            write(strip, size: CGSize(width: 992, height: 236), name: "view-\(c.id)", into: dir)
        }
    }

    private static func write<V: View>(_ content: V, size: CGSize, name: String, into dir: URL) {
        let framed = content
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .compositingGroup()
            .shadow(color: .black.opacity(0.35), radius: 24, y: 12)
            .padding(48)
        let renderer = ImageRenderer(content: framed)
        renderer.scale = 2
        guard let cg = renderer.cgImage,
              let png = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else { return }
        try? png.write(to: dir.appendingPathComponent("\(name).png"))
        print("rendered \(name).png")
    }
}
