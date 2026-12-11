// SitSession — กฎของการนั่ง/พัก/เตือน ล้วนๆ ไม่แตะระบบเลย
// ส่งเหตุการณ์ + เวลาเข้าไป แล้วได้ "สิ่งที่ต้องทำ" กลับมา ทดสอบได้โดยไม่ต้องรอนาฬิกาจริง

import Foundation

/// สถานะของการนั่ง
public enum SitPhase: Equatable, Sendable {
    case sitting   // กำลังนั่ง นับถอยหลังอยู่
    case paused    // หยุดชั่วคราว
    case standUp   // หมดเวลา! กำลังเตือน (ซ้ำทุก 5 นาที)
    case onBreak   // รับทราบแล้ว กำลังพัก
}

/// สิ่งที่เกิดขึ้นกับรอบการนั่ง
public enum SitEvent: Equatable, Sendable {
    case tick(away: Bool)              // ผ่านไป 1 จังหวะ (away = จอดับ/ล็อก/sleep อยู่)
    case backToSeat                    // "กลับมานั่งแล้ว"
    case acknowledge                   // "รับทราบ" หยุดเตือนซ้ำ
    case togglePause
    case reset                         // เวลาเต็ม แล้วหยุดรอ
    case standUpNow                    // ลุกเองก่อนครบเวลา
    case setRules(SitRules)            // เปลี่ยนค่าตั้ง
    case returned(after: TimeInterval) // กลับมาหน้าจอหลังหายไปกี่วินาที
}

/// สิ่งที่ตัวแอปต้องทำต่อ
public enum SitEffect: Equatable, Sendable {
    case alert                    // ส่งการเตือนให้ลุก
    case requestAttention         // เด้งไอคอนใน Dock
    case clearNotifications
    case breakCounted             // นับการลุก +1
    case sat(TimeInterval)        // นั่งจริงไปอีกกี่วินาที (สำหรับสถิติ)
}

public struct SitSession: Equatable, Sendable {
    public private(set) var phase: SitPhase
    public private(set) var rules: SitRules
    public private(set) var endDate: Date
    public private(set) var breakStarted: Date
    public private(set) var nextAlert: Date
    /// ข้อในเช็กลิสต์ที่ติ๊กแล้ว (ล้างทุกครั้งที่เริ่มรอบใหม่)
    public private(set) var checked: Set<Int> = []
    private var pausedRemaining: TimeInterval
    private var lastTick: Date

    public init(rules: SitRules = .standard, now: Date) {
        self.phase = .sitting
        self.rules = rules
        self.endDate = now.addingTimeInterval(rules.sitDuration)
        self.breakStarted = now
        self.nextAlert = now
        self.pausedRemaining = rules.sitDuration
        self.lastTick = now
    }

    public mutating func toggleCheck(_ index: Int) {
        if checked.contains(index) { checked.remove(index) } else { checked.insert(index) }
    }

    // MARK: ค่าที่คำนวณได้ (ส่งเวลาปัจจุบันเข้ามา)

    public var durationMinutes: Int { rules.sitMinutes }
    public var fullDuration: TimeInterval { rules.sitDuration }
    public var isAlerting: Bool { phase == .standUp || phase == .onBreak }

    /// เวลาที่เหลือก่อนต้องลุก
    public func remaining(at now: Date) -> TimeInterval {
        switch phase {
        case .sitting: return max(0, endDate.timeIntervalSince(now))
        case .paused:  return pausedRemaining
        default:       return 0
        }
    }

    /// นั่งมาแล้วกี่วินาทีในรอบนี้
    public func sittingElapsed(at now: Date) -> TimeInterval { fullDuration - remaining(at: now) }

    /// ความคืบหน้า 0...1
    public func progress(at now: Date) -> Double { min(1, max(0, sittingElapsed(at: now) / fullDuration)) }

    public func breakElapsed(at now: Date) -> TimeInterval { max(0, now.timeIntervalSince(breakStarted)) }
    public func nextAlertIn(at now: Date) -> TimeInterval { max(0, nextAlert.timeIntervalSince(now)) }

    /// ข้อความบน menu bar
    public func menuTitle(at now: Date) -> String {
        switch phase {
        case .sitting: return "🪑 \(Fmt.mmss(remaining(at: now)))"
        case .paused:  return "🪑 \(Fmt.mmss(remaining(at: now))) ⏸"
        case .standUp: return "🚶 ลุก!"
        case .onBreak: return "🚶 พัก \(Fmt.mmss(breakElapsed(at: now)))"
        }
    }

    // MARK: จัดการเหตุการณ์

    public mutating func handle(_ event: SitEvent, at now: Date) -> [SitEffect] {
        switch event {
        case .tick(let away):
            return tick(at: now, away: away)

        case .backToSeat:
            // กลับมาจากช่วงเตือน/พัก = ลุกไปแล้ว 1 ครั้ง
            let counted: [SitEffect] = isAlerting ? [.breakCounted] : []
            return counted + startRound(at: now)

        case .acknowledge:
            guard phase == .standUp else { return [] }
            phase = .onBreak
            return [.clearNotifications]

        case .togglePause:
            switch phase {
            case .sitting:
                pausedRemaining = remaining(at: now)
                phase = .paused
            case .paused:
                endDate = now.addingTimeInterval(pausedRemaining)
                phase = .sitting
            default:
                break
            }
            return []

        case .reset:
            pausedRemaining = fullDuration
            phase = .paused
            return [.clearNotifications]

        case .standUpNow:
            // ลุกเองก่อนครบเวลา → เข้าช่วงพักเลย (กลับมานั่งแล้วนับเป็นการลุก 1 ครั้ง)
            guard phase == .sitting || phase == .paused else { return [] }
            phase = .onBreak
            breakStarted = now
            checked = []
            return [.clearNotifications]

        case .setRules(let new):
            let old = rules
            rules = new
            if new.repeatMinutes != old.repeatMinutes, phase == .standUp {
                nextAlert = nextAlertDate(after: now)
            }
            guard new.sitMinutes != old.sitMinutes else { return [] }
            switch phase {
            case .sitting: return startRound(at: now)
            case .paused:  pausedRemaining = fullDuration; return []
            default:       return []
            }

        case .returned(let awayFor):
            lastTick = now   // ไม่นับช่วงที่หายไปเป็นเวลานั่ง
            guard awayFor >= rules.awayThreshold else { return [] }
            // หายไปเกิน 5 นาที = ลุกไปแล้ว
            if phase == .paused {
                pausedRemaining = fullDuration
                return [.breakCounted]
            }
            return [.breakCounted] + startRound(at: now)
        }
    }

    // MARK: ภายใน

    /// เวลาเตือนรอบถัดไป (ปิดเตือนซ้ำ = ไม่มีวันถึง)
    private func nextAlertDate(after now: Date) -> Date {
        rules.repeatInterval.map { now.addingTimeInterval($0) } ?? .distantFuture
    }

    private mutating func tick(at now: Date, away: Bool) -> [SitEffect] {
        let delta = now.timeIntervalSince(lastTick)
        lastTick = now
        var effects: [SitEffect] = []

        // นับเวลานั่งเฉพาะตอนอยู่หน้าจอจริง (delta ใหญ่ = เครื่องเพิ่งตื่น ไม่นับ)
        if phase == .sitting, !away, delta > 0, delta < 5 { effects.append(.sat(delta)) }

        switch phase {
        case .sitting where now >= endDate:
            phase = .standUp
            breakStarted = now
            nextAlert = nextAlertDate(after: now)
            if !away { effects += [.alert, .requestAttention] }
        case .standUp where now >= nextAlert:
            nextAlert = nextAlertDate(after: now)
            if !away { effects.append(.alert) }
        default:
            break
        }
        return effects
    }

    private mutating func startRound(at now: Date) -> [SitEffect] {
        phase = .sitting
        endDate = now.addingTimeInterval(fullDuration)
        lastTick = now
        checked = []
        return [.clearNotifications]
    }

    // MARK: ภาพตัวอย่าง (ใช้ทำภาพหน้าจอใน README)

    public static func snapshot(_ phase: SitPhase, remaining: TimeInterval, at now: Date) -> SitSession {
        var s = SitSession(now: now)
        s.phase = phase
        s.endDate = now.addingTimeInterval(remaining)
        s.pausedRemaining = remaining
        s.breakStarted = now.addingTimeInterval(-133)
        s.nextAlert = now.addingTimeInterval(227)
        if phase == .onBreak { s.checked = [0, 1] }
        return s
    }
}
