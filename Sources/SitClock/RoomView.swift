// RoomView — หน้าต่าง "ห้องของฉัน": ห้อง + ใบเตย + ร้านค้า

import SwiftUI
import UniformTypeIdentifiers
import SitCore

final class RoomUIState: ObservableObject {
    @Published var showShop = true
    @Published var slot: RoomSlot = .view
    @Published var modelVersion = 0
    @Published var notice: String?
}

struct RoomView: View {
    @EnvironmentObject private var sit: SitTimer
    @AppStorage(Pref.roommateTalks) private var talks = true
    @StateObject private var ui = RoomUIState()

    /// ใช้ตอนเรนเดอร์ภาพพรีวิว (SCNView วาดใน ImageRenderer ไม่ได้)
    var roommateImage: NSImage? = nil
    var forceShop: Bool? = nil

    var body: some View {
        HStack(spacing: 0) {
            RoomScene(room: sit.room, date: sit.now, animated: roommateImage == nil) {
                roommate
            } bubble: {
                if talks && !sit.roommateLine.isEmpty { SpeechBubble(text: sit.roommateLine) }
            }
            .overlay(alignment: .topLeading) { topBar.padding(12) }
            .clipped()

            if forceShop ?? ui.showShop {
                ShopPanel(ui: ui, staticLayout: roommateImage != nil)
                    .frame(width: 320)
                    .transition(.move(edge: .trailing))
            }
        }
        .frame(minWidth: 640, minHeight: 420)
        .animation(.easeInOut(duration: 0.2), value: ui.showShop)
    }

    @ViewBuilder
    private var roommate: some View {
        if let img = roommateImage {
            Image(nsImage: img).resizable().scaledToFit()
        } else {
            RoommateView(phase: sit.phase, modelVersion: ui.modelVersion)
                .contentShape(Rectangle())
                .onTapGesture { sit.pokeRoommate() }
                .help("แตะเพื่อให้\(Chatter.name)พูดอีก")
        }
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            CoinBadge(coins: sit.room.coins, reward: sit.lastReward, now: sit.now)
            Text(RoomCatalog.item(sit.room.viewID)?.name ?? "")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Capsule().fill(.ultraThinMaterial))
            Spacer(minLength: 0)
            if roommateImage == nil { roommateMenu; shopButton }
        }
        .overlay(alignment: .bottomLeading) {
            if let n = ui.notice {
                Text(n).font(.system(size: 11, weight: .medium)).padding(6)
                    .background(Capsule().fill(.ultraThinMaterial)).offset(y: 30)
            }
        }
    }

    private var roommateMenu: some View {
            Menu {
                Toggle("ให้\(Chatter.name)พูด", isOn: $talks)
                Button("ให้พูดประโยคใหม่") { sit.pokeRoommate() }
                Divider()
                Button("ใช้โมเดล 3D ของฉัน…") { pickModel() }
                if RoommateModel.customFile != nil {
                    Button("กลับไปใช้\(Chatter.name)แบบเดิม") { RoommateModel.removeCustom(); ui.modelVersion += 1 }
                }
                Button("คู่มือ prompt สร้างโมเดล") {
                    NSWorkspace.shared.open(URL(string: "https://github.com/Micosz/sitclock/blob/main/docs/roommate-model-prompt.md")!)
                }
            } label: {
                Image(systemName: "person.crop.circle")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .padding(6)
            .background(Circle().fill(.ultraThinMaterial))
    }

    private var shopButton: some View {
            Button { ui.showShop.toggle() } label: {
                Label(ui.showShop ? "ปิดร้าน" : "ร้านค้า", systemImage: "bag.fill")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Capsule().fill(.ultraThinMaterial))
            }
            .buttonStyle(.plain)
    }

    private func pickModel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = RoommateModel.extensions.compactMap { UTType(filenameExtension: $0) }
        panel.message = "เลือกไฟล์โมเดล 3D (.usdz .scn .dae .obj)"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try RoommateModel.install(from: url)
            ui.modelVersion += 1
            ui.notice = "ใช้โมเดล \(url.lastPathComponent) แล้ว"
        } catch {
            ui.notice = "เปิดไฟล์นี้ไม่ได้: \(error.localizedDescription)"
        }
    }
}

struct SpeechBubble: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 14, weight: .medium, design: .rounded))
            .foregroundStyle(Color(red: 0.2, green: 0.17, blue: 0.22))
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.95))
                    .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
            )
            .overlay(alignment: .bottomLeading) {
                Triangle().fill(Color.white.opacity(0.95)).frame(width: 14, height: 10)
                    .rotationEffect(.degrees(180)).offset(x: 14, y: 9)
            }
            .id(text)
            .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .bottomLeading)))
            .animation(.easeOut(duration: 0.25), value: text)
    }
}

struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// เหรียญที่มี + "+10" ตอนเพิ่งได้
struct CoinBadge: View {
    let coins: Int
    let reward: (amount: Int, at: Date)?
    let now: Date
    var compact = false

    var body: some View {
        HStack(spacing: 4) {
            Text("🪙")
            Text("\(coins)").monospacedDigit()
            if let r = reward, now.timeIntervalSince(r.at) < 6 {
                Text("+\(r.amount)").foregroundStyle(.green).transition(.opacity)
            }
        }
        .font(.system(size: compact ? 11 : 13, weight: .bold, design: .rounded))
        .padding(.horizontal, compact ? 8 : 10).padding(.vertical, compact ? 4 : 6)
        .background(Capsule().fill(.ultraThinMaterial))
    }
}

// MARK: ร้านค้า

struct ShopPanel: View {
    @EnvironmentObject private var sit: SitTimer
    @ObservedObject var ui: RoomUIState
    /// ไม่ใช้ ScrollView/Lazy (ImageRenderer วาดไม่ได้)
    var staticLayout = false

    private let slotIcons: [RoomSlot: String] = [
        .view: "🏠", .wall: "🧱", .floor: "🪵", .curtain: "🪟", .leftFurniture: "🛋️",
        .rightFurniture: "🪴", .sill: "☕️", .wallDecor: "🖼️", .rug: "🟫", .lamp: "💡",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("ร้านแต่งห้อง").font(.system(size: 16, weight: .bold, design: .rounded))
                Spacer()
                CoinBadge(coins: sit.room.coins, reward: nil, now: sit.now, compact: true)
            }
            Text("ลุก 1 ครั้ง = 10 🪙 · ติ๊กเช็กลิสต์ครบ +5 · นั่งทุก 10 นาที +1")
                .font(.system(size: 11)).foregroundStyle(.secondary)

            Grid(horizontalSpacing: 4, verticalSpacing: 4) {
              ForEach([Array(RoomSlot.allCases.prefix(5)), Array(RoomSlot.allCases.dropFirst(5))], id: \.self) { row in
               GridRow {
                ForEach(row, id: \.self) { slot in
                    Button { ui.slot = slot } label: {
                        VStack(spacing: 1) {
                            Text(slotIcons[slot] ?? "•").font(.system(size: 16))
                            Text(slot.title).font(.system(size: 9)).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 8).fill(ui.slot == slot ? Color.accentColor.opacity(0.22) : Color.primary.opacity(0.05)))
                    }
                    .buttonStyle(.plain)
                }
               }
              }
            }

            HStack {
                Text(ui.slot.title).font(.system(size: 13, weight: .semibold))
                Spacer()
                if ui.slot.canBeEmpty && sit.room.equipped(ui.slot) != nil {
                    Button("เก็บออก") { sit.clearSlot(ui.slot) }.controlSize(.small)
                }
            }

            if staticLayout {
                Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                    let items = RoomCatalog.items(in: ui.slot)
                    ForEach(Array(stride(from: 0, to: min(items.count, 6), by: 2)), id: \.self) { i in
                        GridRow {
                            ShopCard(item: items[i], room: sit.room, date: sit.now) {}
                            if i + 1 < items.count { ShopCard(item: items[i + 1], room: sit.room, date: sit.now) {} }
                        }
                    }
                }
                Spacer(minLength: 0)
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        ForEach(RoomCatalog.items(in: ui.slot)) { item in
                            ShopCard(item: item, room: sit.room, date: sit.now) { tap(item) }
                        }
                    }
                    .padding(.bottom, 8)
                }
            }
        }
        .padding(14)
        .background(.regularMaterial)
    }

    private func tap(_ item: RoomItem) {
        if sit.room.owns(item.id) {
            if sit.room.equipped(item.slot)?.id == item.id, item.slot.canBeEmpty { sit.clearSlot(item.slot) } else { sit.equip(item.id) }
        } else {
            sit.buy(item.id)
        }
    }
}

struct ShopCard: View {
    let item: RoomItem
    let room: RoomState
    let date: Date
    let action: () -> Void

    private var owned: Bool { room.owns(item.id) }
    private var placed: Bool { room.equipped(item.slot)?.id == item.id }
    private var affordable: Bool { room.coins >= item.price }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                thumb
                    .frame(height: 64)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(item.name).font(.system(size: 11, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8)
                Group {
                    if placed { Label("วางอยู่", systemImage: "checkmark.circle.fill").foregroundStyle(.green) }
                    else if owned { Text("มีแล้ว · กดเพื่อวาง").foregroundStyle(.secondary) }
                    else { Text("🪙 \(item.price)").foregroundStyle(affordable ? Color.primary : Color.red.opacity(0.8)) }
                }
                .font(.system(size: 10, weight: .semibold, design: .rounded))
            }
            .padding(6)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(placed ? 0.1 : 0.04)))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(placed ? Color.accentColor : .clear, lineWidth: 2))
            .opacity(owned || affordable ? 1 : 0.55)
        }
        .buttonStyle(.plain)
        .disabled(!owned && !affordable)
        .help(owned ? item.name : affordable ? "ซื้อ \(item.name)" : "ยังมีเหรียญไม่พอ")
    }

    @ViewBuilder
    private var thumb: some View {
        switch item.slot {
        case .view:
            WindowScene(viewID: item.id, date: date, animated: false)
        case .wall:
            swatch(RoomPalette.wall(item.id).base, RoomPalette.wall(item.id).accent)
        case .floor:
            swatch(RoomPalette.floor(item.id).base, RoomPalette.floor(item.id).accent)
        case .rug:
            ZStack {
                Color.primary.opacity(0.06)
                Ellipse().fill(RoomPalette.rug(item.id).base.color).frame(width: 90, height: 40)
                Ellipse().strokeBorder(RoomPalette.rug(item.id).accent.color, lineWidth: 3).frame(width: 70, height: 28)
            }
        case .curtain:
            ZStack {
                Color.primary.opacity(0.06)
                HStack(spacing: 30) {
                    CurtainShape(flip: false).fill(RoomPalette.curtain(item.id).color).frame(width: 24, height: 54)
                    CurtainShape(flip: true).fill(RoomPalette.curtain(item.id).color).frame(width: 24, height: 54)
                }
            }
        default:
            ZStack {
                Color.primary.opacity(0.06)
                Text(item.emoji ?? "✨").font(.system(size: 38))
            }
        }
    }

    private func swatch(_ a: RGB, _ b: RGB) -> some View {
        HStack(spacing: 0) { a.color; b.color.frame(width: 26); a.color }
    }
}
