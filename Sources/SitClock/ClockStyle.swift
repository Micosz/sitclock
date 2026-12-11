// ClockStyle — หน้าตาของตัวเลขนาฬิกา เลือกแยกจากพื้นหลังได้

import SwiftUI

struct ClockStyle: Identifiable, Equatable {
    /// สีของตัวเลข
    enum Ink: Equatable {
        case text       // สีตัวอักษรของพื้นหลัง
        case status     // สีสถานะ (ปกติ → ใกล้ครบ → ถึงเวลาลุก)
        case gradient   // ไล่จากสีตัวอักษรไปสีสถานะ
    }

    let id: String
    let name: String
    let design: Font.Design
    let weight: Font.Weight
    let secondsWeight: Font.Weight
    let ink: Ink
    let glow: Bool
    let size: CGFloat          // คูณกับขนาดปกติ (ตัวหนาต้องเล็กลงนิดหน่อย)

    static let all: [ClockStyle] = [minimal, bold, classic, digital, neon, gradient]
    static func named(_ id: String) -> ClockStyle { all.first { $0.id == id } ?? minimal }

    static let minimal = ClockStyle(id: "minimal", name: "มินิมอล", design: .rounded, weight: .thin,
                                    secondsWeight: .light, ink: .text, glow: false, size: 1)
    static let bold = ClockStyle(id: "bold", name: "ตัวหนา", design: .rounded, weight: .bold,
                                 secondsWeight: .semibold, ink: .text, glow: false, size: 0.86)
    static let classic = ClockStyle(id: "classic", name: "คลาสสิก", design: .serif, weight: .light,
                                    secondsWeight: .regular, ink: .text, glow: false, size: 0.96)
    static let digital = ClockStyle(id: "digital", name: "ดิจิทัล", design: .monospaced, weight: .light,
                                    secondsWeight: .regular, ink: .status, glow: false, size: 0.8)
    static let neon = ClockStyle(id: "neon", name: "นีออน", design: .rounded, weight: .ultraLight,
                                 secondsWeight: .light, ink: .status, glow: true, size: 1)
    static let gradient = ClockStyle(id: "gradient", name: "ไล่สี", design: .rounded, weight: .medium,
                                     secondsWeight: .regular, ink: .gradient, glow: false, size: 0.92)

    /// สีตัวเลขตามสไตล์
    func fill(theme: Theme, status: Color) -> AnyShapeStyle {
        switch ink {
        case .text:     return AnyShapeStyle(theme.text)
        case .status:   return AnyShapeStyle(status)
        case .gradient: return AnyShapeStyle(LinearGradient(colors: [theme.text, status],
                                                            startPoint: .topLeading, endPoint: .bottomTrailing))
        }
    }
}
