// Theme — ชุดสีของการ์ดนาฬิกา แผงเตือน และปุ่ม
// ค่าเริ่มต้นคือ "ตามประเทศ" (สีจากประเทศของห้อง) หรือเลือกธีมสีเองได้ในหน้าตั้งค่า

import SwiftUI
import SitCore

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

    /// รหัสธีม "ตามประเทศ" (ค่าเริ่มต้น)
    static let countryID = "country"

    static let all: [Theme] = basics
    static let basics: [Theme] = [midnight, ocean, forest, dusk, graphite, mono, paper, sakura]
    static func named(_ id: String) -> Theme { all.first { $0.id == id } ?? midnight }

    /// สีการ์ดตามที่ตั้งไว้: "ตามประเทศ" ใช้สีของประเทศ นอกนั้นใช้ธีมสีที่เลือก
    static func card(_ id: String, country: Country?) -> Theme {
        if id == countryID || CountryCatalog.legacyThemes[id] != nil { return forCountry(country) }
        return named(id)
    }

    /// การ์ดสีเข้มอมสีประเทศ อ่านออกทั้งบนผนังสีอ่อนและสีเข้ม
    static func forCountry(_ country: Country?) -> Theme {
        guard let country else { return midnight }
        let a = RGB(hex: country.accent)
        let deep = a.mix(RGB(0.04, 0.05, 0.1), 0.82)
        return Theme(id: countryID, name: "ตาม\(country.name)",
                     background: [deep.color, a.mix(RGB(0.06, 0.07, 0.14), 0.68).color],
                     alertBackground: [Color(hex: 0x1E0B16), Color(hex: 0x45162E)],
                     text: Color(hex: 0xF5F7FF), accent: a.mix(RGB(1, 1, 1), 0.25).color,
                     warn: Color(hex: 0xFBBF24), alert: Color(hex: 0xFB7185), isDark: true)
    }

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
