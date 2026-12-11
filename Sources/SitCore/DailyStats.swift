// DailyStats — สถิติของวันนี้: ลุกกี่ครั้ง นั่งรวมนานเท่าไร
// ขึ้นวันใหม่แล้วเริ่มนับใหม่ จำวันไว้ในหน่วยความจำ ไม่ต้องอ่าน UserDefaults ทุกวินาที

import Foundation

public struct DailyStats {
    public private(set) var breaks = 0
    public private(set) var sitting: TimeInterval = 0
    private var day: String
    private var lastSaved: Date
    private let store: UserDefaults?   // nil = เก็บในหน่วยความจำอย่างเดียว (พรีวิว)
    private let calendar: Calendar

    private enum Keys {
        static let day = "statsDay"
        static let breaks = "breaksToday"
        static let sitting = "sittingToday"
    }

    /// บันทึกเวลานั่งลงดิสก์อย่างน้อยทุกกี่วินาที
    static let saveInterval: TimeInterval = 15

    public init(store: UserDefaults?, now: Date, calendar: Calendar = .current) {
        var cal = calendar
        if cal.identifier != .gregorian {   // เครื่องที่ใช้ปฏิทินพุทธ: คีย์วันต้องเป็นแบบเดียวกันเสมอ
            cal = Calendar(identifier: .gregorian)
            cal.timeZone = calendar.timeZone
        }
        self.calendar = cal
        self.store = store
        self.lastSaved = now
        self.day = Self.dayKey(now, cal)
        if let store, store.string(forKey: Keys.day) == day {
            breaks = store.integer(forKey: Keys.breaks)
            sitting = store.double(forKey: Keys.sitting)
        }
    }

    /// เพิ่มเวลานั่ง (บันทึกเป็นช่วงๆ ไม่ใช่ทุกวินาที)
    public mutating func addSitting(_ seconds: TimeInterval, at now: Date) {
        rollOver(at: now)
        sitting += seconds
        if now.timeIntervalSince(lastSaved) >= Self.saveInterval { save(at: now) }
    }

    public mutating func countBreak(at now: Date) {
        rollOver(at: now)
        breaks += 1
        save(at: now)
    }

    /// ขึ้นวันใหม่ → ล้างสถิติ
    public mutating func rollOver(at now: Date) {
        let today = Self.dayKey(now, calendar)
        guard today != day else { return }
        day = today
        breaks = 0
        sitting = 0
        save(at: now)
    }

    public mutating func save(at now: Date) {
        lastSaved = now
        guard let store else { return }
        store.set(day, forKey: Keys.day)
        store.set(breaks, forKey: Keys.breaks)
        store.set(sitting, forKey: Keys.sitting)
    }

    /// ค่าตัวอย่างสำหรับพรีวิว
    public static func sample(breaks: Int, sitting: TimeInterval, at now: Date) -> DailyStats {
        var s = DailyStats(store: nil, now: now)
        s.breaks = breaks
        s.sitting = sitting
        return s
    }

    private static func dayKey(_ date: Date, _ cal: Calendar) -> String {
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}
