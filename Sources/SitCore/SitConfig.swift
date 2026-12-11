// ค่าคงที่ของแอป และตัวช่วยจัดรูปแบบเวลา

import Foundation

public enum SitConfig {
    public static let durationChoices = [25, 30, 40, 50]
    public static let defaultMinutes = 40
    public static let repeatAlert: TimeInterval = 5 * 60    // เตือนซ้ำทุก 5 นาที
    public static let awayThreshold: TimeInterval = 5 * 60  // หายไปเกิน 5 นาที = ลุกแล้ว
    public static let alertMessage = "ถึงเวลาลุกแล้ว! ยืดตัว บีบสะบัก 10 ครั้ง เดินสัก 3–5 นาที"
    public static let checklist = ["ยืดตัว", "บีบสะบัก 10 ครั้ง", "เดิน 3–5 นาที"]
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
