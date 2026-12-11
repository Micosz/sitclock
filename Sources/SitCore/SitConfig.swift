// ค่าตั้งของกฎการนั่ง (ปรับได้ในแอป) ค่าเริ่มต้น และตัวช่วยจัดรูปแบบเวลา

import Foundation

/// กฎที่ผู้ใช้ปรับได้ ค่าที่เกินช่วงจะถูกบีบให้อยู่ในช่วงเสมอ
public struct SitRules: Equatable, Sendable {
    public static let sitRange = 5...120      // นั่งรอบละกี่นาที
    public static let repeatRange = 0...30    // เตือนซ้ำทุกกี่นาที (0 = ไม่เตือนซ้ำ)
    public static let awayRange = 1...60      // หายไปกี่นาทีถึงนับว่าลุกแล้ว
    public static let standard = SitRules(sitMinutes: 40, repeatMinutes: 5, awayMinutes: 5)

    public var sitMinutes: Int { didSet { sitMinutes = Self.clamp(sitMinutes, Self.sitRange) } }
    public var repeatMinutes: Int { didSet { repeatMinutes = Self.clamp(repeatMinutes, Self.repeatRange) } }
    public var awayMinutes: Int { didSet { awayMinutes = Self.clamp(awayMinutes, Self.awayRange) } }

    public init(sitMinutes: Int, repeatMinutes: Int, awayMinutes: Int) {
        self.sitMinutes = Self.clamp(sitMinutes, Self.sitRange)
        self.repeatMinutes = Self.clamp(repeatMinutes, Self.repeatRange)
        self.awayMinutes = Self.clamp(awayMinutes, Self.awayRange)
    }

    public var sitDuration: TimeInterval { TimeInterval(sitMinutes * 60) }
    public var repeatInterval: TimeInterval? { repeatMinutes > 0 ? TimeInterval(repeatMinutes * 60) : nil }
    public var awayThreshold: TimeInterval { TimeInterval(awayMinutes * 60) }

    private static func clamp(_ v: Int, _ r: ClosedRange<Int>) -> Int { min(r.upperBound, max(r.lowerBound, v)) }
}

public enum SitConfig {
    /// ปุ่มลัดเวลานั่งในเมนู (ตั้งเป็นค่าอื่นได้ในหน้าตั้งค่า)
    public static let durationPresets = [25, 30, 40, 50]
    public static let defaultChecklist = ["ยืดตัว", "บีบสะบัก 10 ครั้ง", "เดิน 3–5 นาที"]
    public static let maxChecklistItems = 6

    /// ข้อความในการแจ้งเตือน สร้างจากเช็กลิสต์ที่ผู้ใช้ตั้งไว้
    public static func alertMessage(checklist: [String]) -> String {
        let items = checklist.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        return items.isEmpty ? "ถึงเวลาลุกแล้ว! ลุกขึ้นยืดเส้นยืดสายสักหน่อย"
                             : "ถึงเวลาลุกแล้ว! " + items.joined(separator: " · ")
    }
}

/// ตัวช่วยจัดรูปแบบเวลา
public enum Fmt {
    public static func mmss(_ t: TimeInterval) -> String {
        let s = max(0, Int(t.rounded(.up)))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    public static func hoursMinutes(_ t: TimeInterval) -> String {
        let m = Int(t) / 60
        if m < 60 { return "\(m) นาที" }
        return m % 60 == 0 ? "\(m / 60) ชม." : "\(m / 60) ชม. \(m % 60) นาที"
    }
}
