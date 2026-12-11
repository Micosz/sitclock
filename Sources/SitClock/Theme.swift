// Theme — ชุดสีของนาฬิกา เลือกได้จากปุ่มตั้งค่า

import SwiftUI

struct Theme: Identifiable, Equatable {
    let id: String
    let name: String
    let background: [Color]      // ไล่สีพื้นหลังปกติ
    let alertBackground: [Color] // ไล่สีพื้นหลังตอนเตือนให้ลุก
    let text: Color
    let accent: Color            // สีหลอดเวลานั่งตอนปกติ
    let warn: Color              // ใกล้หมดเวลา
    let alert: Color             // หมดเวลา
    let isDark: Bool

    var secondary: Color { text.opacity(0.55) }
    var faint: Color { text.opacity(0.08) }

    static let all: [Theme] = [midnight, paper, forest, dusk, mono]
    static func named(_ id: String) -> Theme { all.first { $0.id == id } ?? midnight }

    static let midnight = Theme(
        id: "midnight", name: "Midnight",
        background: [Color(hex: 0x0B1020), Color(hex: 0x18213F)],
        alertBackground: [Color(hex: 0x1E0B16), Color(hex: 0x45162E)],
        text: Color(hex: 0xEEF1FF), accent: Color(hex: 0x5EEAD4),
        warn: Color(hex: 0xFBBF24), alert: Color(hex: 0xFB7185), isDark: true)

    static let paper = Theme(
        id: "paper", name: "Paper",
        background: [Color(hex: 0xF7F2E8), Color(hex: 0xECE3D1)],
        alertBackground: [Color(hex: 0xFCEBDF), Color(hex: 0xF6D2C1)],
        text: Color(hex: 0x2B2620), accent: Color(hex: 0x2F855A),
        warn: Color(hex: 0xC05621), alert: Color(hex: 0xC53030), isDark: false)

    static let forest = Theme(
        id: "forest", name: "Forest",
        background: [Color(hex: 0x0C211B), Color(hex: 0x1B3F33)],
        alertBackground: [Color(hex: 0x2A1810), Color(hex: 0x4D2A17)],
        text: Color(hex: 0xE7F4EC), accent: Color(hex: 0xA7F3D0),
        warn: Color(hex: 0xFCD34D), alert: Color(hex: 0xFDA4AF), isDark: true)

    static let dusk = Theme(
        id: "dusk", name: "Dusk",
        background: [Color(hex: 0x231634), Color(hex: 0x4A2445)],
        alertBackground: [Color(hex: 0x3A1020), Color(hex: 0x6B1E35)],
        text: Color(hex: 0xFFF1E8), accent: Color(hex: 0xFDBA74),
        warn: Color(hex: 0xFDE047), alert: Color(hex: 0xFB7185), isDark: true)

    static let mono = Theme(
        id: "mono", name: "Mono",
        background: [Color(hex: 0x000000), Color(hex: 0x0D0D0D)],
        alertBackground: [Color(hex: 0x140606), Color(hex: 0x260A0A)],
        text: Color(hex: 0xF5F5F5), accent: Color(hex: 0xF5F5F5),
        warn: Color(hex: 0xFACC15), alert: Color(hex: 0xF87171), isDark: true)
}

extension Color {
    /// สร้างสีจากเลขฐาน 16 เช่น Color(hex: 0x5EEAD4)
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}
