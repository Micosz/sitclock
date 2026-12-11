// Pet — สัตว์เลี้ยงตัวเล็กที่เดินอยู่ด้านล่างหน้าต่างนาฬิกา และทำท่าตามสถานะการนั่ง
// นั่งอยู่: เดินไปมา · หยุดชั่วคราว: หลับ · ถึงเวลาลุก: กระโดดเรียก · พักอยู่: ดีใจ

import SwiftUI
import SitCore

struct Pet: Identifiable, Equatable {
    let id: String
    let name: String
    let emoji: String?          // nil = วาดเอง (ส้มจี๊ด)
    let facesLeft: Bool         // emoji เดินหันซ้ายอยู่แล้ว ต้องกลับด้านตอนเดินไปขวา

    static let all: [Pet] = [buddy, cat, dog, rabbit, penguin, hamster]
    static func named(_ id: String) -> Pet { all.first { $0.id == id } ?? cat }

    static let buddy = Pet(id: "buddy", name: "ส้มจี๊ด", emoji: nil, facesLeft: false)
    static let cat = Pet(id: "cat", name: "แมว", emoji: "🐈", facesLeft: true)
    static let dog = Pet(id: "dog", name: "หมา", emoji: "🐕", facesLeft: true)
    static let rabbit = Pet(id: "rabbit", name: "กระต่าย", emoji: "🐇", facesLeft: true)
    static let penguin = Pet(id: "penguin", name: "เพนกวิน", emoji: "🐧", facesLeft: false)
    static let hamster = Pet(id: "hamster", name: "แฮมสเตอร์", emoji: "🐹", facesLeft: false)
}

/// ตัวสัตว์เลี้ยง (ไม่ขยับ) ใช้ทั้งบนนาฬิกาและในหน้าตั้งค่า
struct PetFigure: View {
    let pet: Pet
    let size: CGFloat

    var body: some View {
        if let emoji = pet.emoji {
            Text(emoji).font(.system(size: size))
        } else {
            BuddyShape(size: size)
        }
    }
}

/// "ส้มจี๊ด" ตัวกลมสีส้มที่วาดเอง: ตัว ตา แก้ม เท้า และใบไม้บนหัว
private struct BuddyShape: View {
    let size: CGFloat

    var body: some View {
        let w = size * 1.05
        ZStack {
            // เท้า
            HStack(spacing: w * 0.22) {
                Capsule().fill(Color(hex: 0xC2410C)).frame(width: w * 0.2, height: w * 0.12)
                Capsule().fill(Color(hex: 0xC2410C)).frame(width: w * 0.2, height: w * 0.12)
            }
            .offset(y: w * 0.42)
            // ตัว
            Ellipse()
                .fill(RadialGradient(colors: [Color(hex: 0xFDBA74), Color(hex: 0xF97316)],
                                     center: .init(x: 0.35, y: 0.3), startRadius: 0, endRadius: w * 0.7))
                .frame(width: w, height: w * 0.88)
            // ใบไม้
            Ellipse().fill(Color(hex: 0x22C55E))
                .frame(width: w * 0.3, height: w * 0.14)
                .rotationEffect(.degrees(-25))
                .offset(x: w * 0.1, y: -w * 0.48)
            // ตา + แก้ม
            HStack(spacing: w * 0.24) {
                Circle().fill(Color(hex: 0x1F2937)).frame(width: w * 0.11)
                Circle().fill(Color(hex: 0x1F2937)).frame(width: w * 0.11)
            }
            .offset(y: -w * 0.04)
            HStack(spacing: w * 0.42) {
                Circle().fill(Color(hex: 0xFB7185).opacity(0.6)).frame(width: w * 0.12)
                Circle().fill(Color(hex: 0xFB7185).opacity(0.6)).frame(width: w * 0.12)
            }
            .offset(y: w * 0.1)
        }
        .frame(width: w, height: w)
    }
}

/// สัตว์เลี้ยงที่เดินอยู่บนพื้นของหน้าต่าง
struct PetStage: View {
    let pet: Pet
    let phase: SitPhase
    let now: Date
    let theme: Theme
    let scale: CGFloat
    let width: CGFloat

    /// เดินไปกลับใช้เวลารอบละ 60 วินาที
    private static let lap: Double = 60

    var body: some View {
        let t = now.timeIntervalSince1970
        let tick = Int(t)
        let size = 34 * scale
        let margin = 28 * scale
        let track = max(0, width - margin * 2 - size)

        // ตำแหน่ง: นั่งอยู่ = เดินไปกลับ, สถานะอื่น = ยืนที่เดิม (มุมซ้าย)
        let walking = phase == .sitting
        let u = (t.truncatingRemainder(dividingBy: Self.lap)) / Self.lap      // 0..1
        let goingRight = u < 0.5
        let x = walking ? track * (goingRight ? u * 2 : 2 - u * 2) : track * 0.06
        let flip = pet.facesLeft == goingRight     // หันหน้าไปทางที่เดิน

        let hop: CGFloat = {
            switch phase {
            case .standUp: return tick % 2 == 0 ? -18 * scale : 0     // กระโดดเรียก
            case .onBreak: return tick % 2 == 0 ? -6 * scale : 0      // ดีใจ
            case .sitting: return tick % 2 == 0 ? -2 * scale : 0      // เดินเด้งๆ
            case .paused:  return 0
            }
        }()

        return HStack(alignment: .top, spacing: 4 * scale) {
            PetFigure(pet: pet, size: size)
                .scaleEffect(x: walking && flip ? -1 : 1, y: 1)
                .rotationEffect(.degrees(phase == .paused ? -8 : 0))
                .offset(y: hop)
            // คำพูดอยู่ข้างๆ ไม่บังการ์ด
            bubble
                .font(.system(size: 12 * scale, weight: .semibold, design: .rounded))
                .padding(.horizontal, 8 * scale)
                .padding(.vertical, 4 * scale)
                .background(Capsule().fill(theme.isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.07)))
                .opacity(bubbleText == nil ? 0 : 1)
        }
        .foregroundStyle(theme.text)
        .offset(x: x)
        .frame(width: width, alignment: .leading)
        .padding(.leading, margin)
        .animation(.easeInOut(duration: phase == .standUp ? 0.35 : 1), value: tick)
        .animation(.spring(duration: 0.6), value: phase)
        .allowsHitTesting(false)
    }

    private var bubbleText: String? {
        switch phase {
        case .sitting: return nil
        case .paused:  return "💤"
        case .standUp: return "ลุกกัน!"
        case .onBreak: return "เยี่ยมมาก ❤️"
        }
    }

    @ViewBuilder private var bubble: some View { Text(bubbleText ?? " ") }
}
