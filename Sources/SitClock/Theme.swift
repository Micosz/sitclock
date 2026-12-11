// Theme — ชุดสีพื้นหลัง (และสีหลอด/สีเตือน) เลือกได้ในหน้าตั้งค่า

import SwiftUI

struct Theme: Identifiable, Equatable {
    /// ลวดลายประจำธีมประเทศ
    enum Motif: Equatable {
        case stripes([Color], weights: [CGFloat])   // แถบธงแนวนอนที่ขอบล่าง
        case tricolor([Color])                      // แถบสามสีเรียงซ้ายไปขวาที่ขอบล่าง
        case sun(Color)                             // วงกลมจางๆ หลังนาฬิกา
        case yinYang(Color, Color)                  // วงกลมสองสี บน/ล่าง
    }

    let id: String
    let name: String
    let background: [Color]      // ไล่สีพื้นหลังปกติ
    let alertBackground: [Color] // ไล่สีพื้นหลังตอนเตือนให้ลุก
    let text: Color
    let accent: Color            // สีหลอดเวลานั่งตอนปกติ
    let warn: Color              // ใกล้หมดเวลา
    let alert: Color             // หมดเวลา
    let isDark: Bool
    var motif: Motif? = nil

    var secondary: Color { text.opacity(0.55) }
    var faint: Color { text.opacity(0.08) }

    static let all: [Theme] = basics + countries
    static let basics: [Theme] = [midnight, ocean, forest, dusk, graphite, mono, paper, sakura]
    static let countries: [Theme] = [thailand, japan, korea, france]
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

    static let ocean = Theme(
        id: "ocean", name: "Ocean",
        background: [Color(hex: 0x031B2E), Color(hex: 0x0B3B5C)],
        alertBackground: [Color(hex: 0x2A0F1E), Color(hex: 0x52213A)],
        text: Color(hex: 0xE6F6FF), accent: Color(hex: 0x38BDF8),
        warn: Color(hex: 0xFCD34D), alert: Color(hex: 0xFB7185), isDark: true)

    static let graphite = Theme(
        id: "graphite", name: "Graphite",
        background: [Color(hex: 0x1C1C1E), Color(hex: 0x2C2C30)],
        alertBackground: [Color(hex: 0x2A1515), Color(hex: 0x3D1C1C)],
        text: Color(hex: 0xF2F2F7), accent: Color(hex: 0x0A84FF),
        warn: Color(hex: 0xFF9F0A), alert: Color(hex: 0xFF453A), isDark: true)

    static let sakura = Theme(
        id: "sakura", name: "Sakura",
        background: [Color(hex: 0xFFF1F3), Color(hex: 0xFBDDE4)],
        alertBackground: [Color(hex: 0xFFE4D6), Color(hex: 0xFBC7B5)],
        text: Color(hex: 0x3A2230), accent: Color(hex: 0xD9468F),
        warn: Color(hex: 0xD97706), alert: Color(hex: 0xDC2626), isDark: false)

    // MARK: ธีมประเทศ

    static let thailand = Theme(
        id: "thailand", name: "🇹🇭 ไทย",
        background: [Color(hex: 0x0E1A3A), Color(hex: 0x23306A)],
        alertBackground: [Color(hex: 0x3A0E18), Color(hex: 0x6A1A2A)],
        text: Color(hex: 0xFFF8E7), accent: Color(hex: 0xF5C542),
        warn: Color(hex: 0xFB923C), alert: Color(hex: 0xF87171), isDark: true,
        motif: .stripes([Color(hex: 0xA51931), Color(hex: 0xF4F5F8), Color(hex: 0x2D2A4A),
                         Color(hex: 0xF4F5F8), Color(hex: 0xA51931)], weights: [1, 1, 2, 1, 1]))

    static let japan = Theme(
        id: "japan", name: "🇯🇵 ญี่ปุ่น",
        background: [Color(hex: 0xFBF8F2), Color(hex: 0xEFE8DC)],
        alertBackground: [Color(hex: 0xFCE9E4), Color(hex: 0xF5CFC5)],
        text: Color(hex: 0x1F1A17), accent: Color(hex: 0xBC002D),
        warn: Color(hex: 0xC2410C), alert: Color(hex: 0xBC002D), isDark: false,
        motif: .sun(Color(hex: 0xBC002D)))

    static let korea = Theme(
        id: "korea", name: "🇰🇷 เกาหลี",
        background: [Color(hex: 0xF8F9FB), Color(hex: 0xE6EAF2)],
        alertBackground: [Color(hex: 0xFCE8EA), Color(hex: 0xF5CDD2)],
        text: Color(hex: 0x111827), accent: Color(hex: 0x0047A0),
        warn: Color(hex: 0xD97706), alert: Color(hex: 0xCD2E3A), isDark: false,
        motif: .yinYang(Color(hex: 0xCD2E3A), Color(hex: 0x0047A0)))

    static let france = Theme(
        id: "france", name: "🇫🇷 ฝรั่งเศส",
        background: [Color(hex: 0x0B1530), Color(hex: 0x1A2752)],
        alertBackground: [Color(hex: 0x2E0D14), Color(hex: 0x561826)],
        text: Color(hex: 0xF5F7FF), accent: Color(hex: 0x60A5FA),
        warn: Color(hex: 0xFBBF24), alert: Color(hex: 0xEF4135), isDark: true,
        motif: .tricolor([Color(hex: 0x0055A4), Color(hex: 0xFFFFFF), Color(hex: 0xEF4135)]))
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
