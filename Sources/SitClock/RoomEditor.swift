// RoomEditor — แผงเลือกแบบของช่องในห้อง เลื่อนขึ้นจากด้านล่างของหน้านาฬิกาในโหมดแต่งห้อง

import SwiftUI
import SitCore

/// แถบบนสุดตอนอยู่ในโหมดแต่งห้อง
struct EditBanner: View {
    let coins: Int
    let done: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "paintbrush.fill")
            Text("แต่งห้อง · คลิกกรอบเพื่อเลือกของ").lineLimit(1).minimumScaleFactor(0.7)
            Text("🪙 \(coins)").monospacedDigit()
            Button("เสร็จ", action: done)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .keyboardShortcut(.escape, modifiers: [])
        }
        .font(.system(size: 12, weight: .semibold, design: .rounded))
        .padding(.leading, 12).padding(.trailing, 6).padding(.vertical, 5)
        .background(Capsule().fill(.regularMaterial))
        .shadow(color: .black.opacity(0.2), radius: 6, y: 2)
    }
}

/// แผงเลือกแบบของช่องหนึ่ง: เห็นว่าชิ้นไหนมีแล้ว ใส่อยู่ หรือต้องซื้อ กดแล้วซื้อ/ใส่ได้ทันที
struct SlotPicker: View {
    @EnvironmentObject private var sit: SitTimer
    let slot: RoomSlot
    /// ความกว้างของแผง (การ์ดที่ล้นจะเลื่อนดูได้)
    let width: CGFloat
    /// ไม่ใช้ ScrollView (ImageRenderer วาดไม่ได้)
    var staticLayout = false
    let close: () -> Void

    private var items: [RoomItem] { RoomCatalog.items(in: slot) }

    /// ช่องนี้มีของที่สลับสถานะได้ไหม (ม่าน ไฟ หน้าต่าง โคมไฟ)
    private var toggle: RoomToggle? {
        switch slot {
        case .curtain: return sit.room.equipped(.curtain) == nil ? nil : .curtain
        case .ceiling: return sit.room.equipped(.ceiling) == nil ? nil : .ceilingLight
        case .view: return .window
        case .cornerLeft, .cornerRight: return sit.room.equipped(slot)?.isFloorLamp == true ? .floorLamp : nil
        default: return nil
        }
    }

    private func toggleLabel(_ t: RoomToggle) -> String {
        let r = sit.room
        switch t {
        case .curtain: return ["open": "ม่าน: เปิด", "half": "ม่าน: ปิดครึ่ง", "closed": "ม่าน: ปิด"][r.curtain.rawValue] ?? ""
        case .ceilingLight: return r.ceilingLightOn ? "💡 ไฟเปิดอยู่" : "ไฟปิดอยู่"
        case .window: return r.windowOpen ? "🪟 หน้าต่างเปิด" : "🪟 หน้าต่างปิด"
        case .floorLamp: return r.floorLampOn ? "💡 โคมเปิดอยู่" : "โคมปิดอยู่"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(slot.title).font(.system(size: 14, weight: .bold, design: .rounded)).fixedSize()
                Text("ลุก 1 ครั้ง = 10 🪙 · เช็กลิสต์ครบ +5 · นั่งทุก 10 นาที +1")
                    .font(.system(size: 10.5)).foregroundStyle(.secondary).lineLimit(1).truncationMode(.tail)
                Spacer(minLength: 4)
                if let t = toggle {
                    Button { withAnimation(.spring(duration: 0.5)) { sit.toggle(t) } } label: {
                        Text(toggleLabel(t)).font(.system(size: 11, weight: .semibold, design: .rounded)).fixedSize()
                    }
                    .buttonStyle(.bordered).controlSize(.small)
                }
                Text("🪙 \(sit.room.coins)").font(.system(size: 12, weight: .bold, design: .rounded)).monospacedDigit()
                Button(action: close) { Image(systemName: "xmark.circle.fill").font(.system(size: 16)) }
                    .buttonStyle(.plain).foregroundStyle(.secondary).help("ปิดแผง")
            }
            .frame(width: width - 24)
            if staticLayout {
                HStack(spacing: 8) { cards }
                    .frame(width: width - 24, alignment: .leading)
                    .clipped()
            } else {
                ScrollView(.horizontal, showsIndicators: true) {
                    HStack(spacing: 8) { cards }.padding(.bottom, 6)
                }
            }
        }
        .padding(12)
        .frame(width: width, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.regularMaterial))
        .shadow(color: .black.opacity(0.25), radius: 12, y: 4)
    }

    @ViewBuilder
    private var cards: some View {
        if slot == .view {
            // ประเทศแบ่งตามทวีป เลือกได้ฟรีทุกประเทศ
            ForEach(Continent.allCases, id: \.self) { continent in
                let list = CountryCatalog.countries(in: continent)
                if !list.isEmpty {
                    Text(continent.title)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                        .fixedSize()
                        .rotationEffect(.degrees(-90))
                        .frame(width: 14)
                    ForEach(list) { c in
                        CountryCard(country: c, selected: sit.room.country == c, date: sit.now) { sit.chooseCountry(c.id) }
                            .fixedSize()
                    }
                }
            }
        } else if slot.canBeEmpty {
            EmptyCard(selected: sit.room.equipped(slot) == nil) { sit.clearSlot(slot) }.fixedSize()
        }
        if slot != .view {
        ForEach(staticLayout ? Array(items.prefix(7)) : items) { item in
            ItemCard(item: item, room: sit.room, date: sit.now) { tap(item) }.fixedSize()
        }
        }
    }

    private func tap(_ item: RoomItem) {
        if sit.room.owns(item.id) { sit.equip(item.id) } else { sit.buy(item.id) }
    }
}

/// ตัวเลือก "ว่าง"
private struct EmptyCard: View {
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.secondary.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    .overlay(Image(systemName: "nosign").font(.system(size: 22)).foregroundStyle(.secondary))
                    .frame(width: 92, height: 58)
                Text("ว่าง").font(.system(size: 11, weight: .medium))
                Group {
                    if selected { Label("ใส่อยู่", systemImage: "checkmark.circle.fill").foregroundStyle(.green) }
                    else { Text("เก็บออก").foregroundStyle(.secondary) }
                }
                .font(.system(size: 10, weight: .semibold, design: .rounded))
            }
            .padding(6)
            .background(cardShape.fill(Color.primary.opacity(selected ? 0.1 : 0.04)))
            .overlay(cardShape.strokeBorder(selected ? Color.accentColor : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }
}

private let cardShape = RoundedRectangle(cornerRadius: 10, style: .continuous)

/// การ์ดประเทศ: วิว + ธง + ชื่อ (ฟรีทุกประเทศ)
private struct CountryCard: View {
    let country: Country
    let selected: Bool
    let date: Date
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                WindowScene(viewID: country.viewID, date: date, animated: false)
                    .frame(width: 92, height: 58)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text("\(country.flag) \(country.name)").font(.system(size: 11, weight: .medium))
                    .lineLimit(1).minimumScaleFactor(0.6).frame(width: 92)
                Group {
                    if selected { Label("ใส่อยู่", systemImage: "checkmark.circle.fill").foregroundStyle(.green) }
                    else { Text("ฟรี · ได้ชุดประเทศ").foregroundStyle(.secondary) }
                }
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(6)
            .background(cardShape.fill(Color.primary.opacity(selected ? 0.1 : 0.04)))
            .overlay(cardShape.strokeBorder(selected ? Color.accentColor : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .help("เลือก\(country.name): เปลี่ยนวิว และได้ผนัง พื้น ม่าน และของประจำชาติ")
    }
}

/// การ์ดของหนึ่งชิ้น: ใส่อยู่ / มีแล้ว / ราคา / เหรียญยังขาดอีกเท่าไร
struct ItemCard: View {
    let item: RoomItem
    let room: RoomState
    let date: Date
    let action: () -> Void

    private var owned: Bool { room.owns(item.id) }
    private var placed: Bool { room.equipped(item.slot)?.id == item.id }
    private var affordable: Bool { room.coins >= item.price }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                ItemThumb(item: item, date: date)
                    .frame(width: 92, height: 58)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(item.name).font(.system(size: 11, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7)
                    .frame(width: 92)
                Group {
                    if placed { Label("ใส่อยู่", systemImage: "checkmark.circle.fill").foregroundStyle(.green) }
                    else if owned { Text("มีแล้ว").foregroundStyle(.secondary) }
                    else if item.price == 0 {
                        Text(item.country.flatMap { CountryCatalog.country($0) }.map { "ฟรี · ชุด\($0.flag)" } ?? "ฟรี")
                            .foregroundStyle(.green)
                    }
                    else if affordable { Text("🪙 \(item.price)") }
                    else { Text("🪙 \(item.price) · ขาดอีก \(item.price - room.coins)").foregroundStyle(Color.red.opacity(0.85)) }
                }
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(6)
            .background(cardShape.fill(Color.primary.opacity(placed ? 0.1 : 0.04)))
            .overlay(cardShape.strokeBorder(placed ? Color.accentColor : .clear, lineWidth: 2))
            .opacity(owned || affordable ? 1 : 0.6)
        }
        .buttonStyle(.plain)
        .disabled(!owned && !affordable)
        .help(owned ? item.name : affordable ? "ซื้อ \(item.name) แล้วใส่เลย" : "ยังมีเหรียญไม่พอ ขาดอีก \(item.price - room.coins) 🪙")
    }
}

/// รูปตัวอย่างของชิ้นนั้น
struct ItemThumb: View {
    let item: RoomItem
    let date: Date

    var body: some View {
        switch item.slot {
        case .bigLeft, .bigRight, .table, .shelf:
            ZStack {
                Color.primary.opacity(0.06)
                if let d = item.design {
                    FurnitureArt(design: d, topper: item.emoji)
                        .frame(width: item.slot == .shelf ? 76 : 64, height: item.slot == .shelf ? 34 : (item.slot == .table ? 40 : 54))
                } else {
                    Text(item.emoji ?? "✨").font(.system(size: 34))
                }
            }
        case .view:
            WindowScene(viewID: item.id, date: date, animated: false)
        case .wall:
            swatch(RoomPalette.wall(item.id).base, RoomPalette.wall(item.id).accent)
        case .floor:
            swatch(RoomPalette.floor(item.id).base, RoomPalette.floor(item.id).accent)
        case .rug:
            ZStack {
                Color.primary.opacity(0.06)
                RugThumb(id: item.id).frame(width: 80, height: 40)
            }
        case .curtain:
            ZStack {
                Color.primary.opacity(0.06)
                let c = RoomPalette.curtain(item.id).color
                switch item.design {
                case "blind":
                    VStack(spacing: 0) {
                        Capsule().fill(Color.brown).frame(width: 56, height: 5)
                        Rectangle().fill(c).frame(width: 50, height: 30)
                        Rectangle().stroke(Color.primary.opacity(0.15)).frame(width: 50, height: 18)
                    }
                case "cafe":
                    VStack(spacing: 0) {
                        Rectangle().stroke(Color.primary.opacity(0.15)).frame(width: 56, height: 22)
                        HStack(spacing: 20) {
                            CurtainShape(flip: false).fill(c).frame(width: 18, height: 28)
                            CurtainShape(flip: true).fill(c).frame(width: 18, height: 28)
                        }
                    }
                default:
                    HStack(spacing: 28) {
                        CurtainShape(flip: false).fill(c).opacity(item.design == "sheer" ? 0.6 : 1).frame(width: 20, height: 50)
                        CurtainShape(flip: true).fill(c).opacity(item.design == "sheer" ? 0.6 : 1).frame(width: 20, height: 50)
                    }
                }
            }
        default:
            ZStack {
                Color.primary.opacity(0.06)
                Text(item.emoji ?? "✨").font(.system(size: 34))
            }
        }
    }

    private func swatch(_ a: RGB, _ b: RGB) -> some View {
        HStack(spacing: 0) { a.color; b.color.frame(width: 22); a.color }
    }
}

private func stripeStops(_ a: Color, _ b: Color) -> [Gradient.Stop] {
    var stops: [Gradient.Stop] = []
    for i in 0..<8 {
        let c: Color = i % 2 == 0 ? a : b
        let start = Double(i) / 8.0, end = Double(i + 1) / 8.0
        stops.append(Gradient.Stop(color: c, location: start))
        stops.append(Gradient.Stop(color: c, location: end))
    }
    return stops
}

/// ตัวอย่างพรมในแผงเลือกของ (ทรงตามแบบ)
private struct RugThumb: View {
    let id: String
    var body: some View {
        let p = RoomPalette.rug(id)
        switch RoomCatalog.item(id)?.design {
        case "persian", "checker":
            RoundedRectangle(cornerRadius: 4).fill(p.base.color)
                .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(p.accent.color, lineWidth: 3).padding(4))
        case "stripes":
            Ellipse().fill(LinearGradient(stops: stripeStops(p.base.color, p.accent.color), startPoint: .leading, endPoint: .trailing))
        case "cloud":
            HStack(spacing: -14) { ForEach(0..<3, id: \.self) { _ in Circle().fill(p.base.color) } }
                .overlay(Capsule().stroke(p.accent.color, lineWidth: 1))
        default:
            Ellipse().fill(p.base.color).overlay(Ellipse().strokeBorder(p.accent.color, lineWidth: 3).padding(6))
        }
    }
}
