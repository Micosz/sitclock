// Chatter — ประโยคสุ่มของ "ใบเตย" เพื่อนร่วมห้อง (ไม่ได้ตอบกลับ แค่พูดไปเรื่อยๆ)
// เลือกตามสถานะการนั่ง ช่วงเวลา และวิวนอกหน้าต่าง ผสมกับแม่แบบประโยค จนได้หลายพันแบบ
// และไม่พูดซ้ำกับที่เพิ่งพูดไป

import Foundation

public struct ChatContext: Equatable, Sendable {
    public var phase: SitPhase
    public var hour: Int                 // 0...23
    public var viewID: String
    public var sittingMinutes: Int       // นั่งมาแล้วกี่นาทีในรอบนี้
    public var breaksToday: Int

    public init(phase: SitPhase, hour: Int, viewID: String = "view.city", sittingMinutes: Int = 0, breaksToday: Int = 0) {
        self.phase = phase; self.hour = hour; self.viewID = viewID
        self.sittingMinutes = sittingMinutes; self.breaksToday = breaksToday
    }
}

/// สุ่มแบบกำหนด seed ได้ (ให้เทสต์ได้ผลเหมือนเดิมทุกครั้ง)
public struct SplitMix64: RandomNumberGenerator, Sendable {
    private var state: UInt64
    public init(seed: UInt64) { state = seed }
    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

public struct Chatter: Sendable {
    public static let name = "ใบเตย"
    /// จำประโยคล่าสุดกี่ประโยคเพื่อไม่ให้ซ้ำ
    public static let memory = 120

    private var rng: SplitMix64
    private var recent: [String] = []

    public init(seed: UInt64 = UInt64(Date().timeIntervalSince1970 * 1000)) {
        rng = SplitMix64(seed: seed)
    }

    /// ประโยคถัดไปสำหรับสถานการณ์นี้
    public mutating func line(for ctx: ChatContext) -> String {
        for _ in 0..<8 {
            let s = compose(ctx)
            if !recent.contains(s) { remember(s); return s }
        }
        // หมวดเล็กใช้จนซ้ำแล้ว → หยิบจากประโยคผสมที่มีเป็นพันแบบแทน
        var s = ""
        for _ in 0..<8 {
            s = "\(pick(Bank.openers)) \(pick(Bank.thoughts)) \(pick(Bank.closers))"
            if !recent.contains(s) { break }
        }
        remember(s)
        return s
    }

    private mutating func remember(_ s: String) {
        recent.append(s)
        if recent.count > Self.memory { recent.removeFirst(recent.count - Self.memory) }
    }

    // MARK: เลือกหมวด

    private mutating func compose(_ ctx: ChatContext) -> String {
        let roll = Int.random(in: 0..<100, using: &rng)
        switch ctx.phase {
        case .standUp:
            return roll < 75 ? pick(Bank.standUp) : fill(pick(Bank.standUpTemplates), ctx)
        case .onBreak:
            return roll < 70 ? pick(Bank.onBreak) : fill(pick(Bank.breakTemplates), ctx)
        case .paused:
            return roll < 50 ? pick(Bank.paused) : generic(ctx)
        case .sitting:
            if roll < 15 { return fill(pick(Bank.sittingTemplates), ctx) }
            if roll < 32 { return pick(Bank.time(ctx.hour)) }
            if roll < 45 { return pick(Bank.view(ctx.viewID)) }
            return generic(ctx)
        }
    }

    private mutating func generic(_ ctx: ChatContext) -> String {
        let roll = Int.random(in: 0..<100, using: &rng)
        if roll < 30 { return pick(Bank.random) }
        if roll < 42 { return "\(pick(Bank.openers)) \(pick(Bank.thoughts))" }
        if roll < 55 { return "\(pick(Bank.openers)) \(pick(Bank.thoughts)) \(pick(Bank.closers))" }
        if roll < 75 { return fill(pick(Bank.foodTemplates), ctx) }
        if roll < 90 { return fill(pick(Bank.activityTemplates), ctx) }
        return pick(Bank.time(ctx.hour))
    }

    private mutating func pick(_ list: [String]) -> String { list.randomElement(using: &rng) ?? "" }

    /// เติมช่องว่างในแม่แบบ เช่น "อยากกิน{food}จัง"
    private mutating func fill(_ template: String, _ ctx: ChatContext) -> String {
        var s = template
        for key in ["{food}", "{drink}", "{activity}", "{stretch}", "{place}", "{min}", "{breaks}"] where s.contains(key) {
            s = s.replacingOccurrences(of: key, with: draw(for: key, ctx))
        }
        return s
    }

    private mutating func draw(for key: String, _ ctx: ChatContext) -> String {
        switch key {
        case "{food}": return pick(Bank.foods)
        case "{drink}": return pick(Bank.drinks)
        case "{activity}": return pick(Bank.activities)
        case "{stretch}": return pick(Bank.stretches)
        case "{place}": return pick(Bank.places)
        case "{min}": return "\(ctx.sittingMinutes)"
        case "{breaks}": return "\(ctx.breaksToday)"
        default: return ""
        }
    }

    /// จำนวนประโยคที่เป็นไปได้ทั้งหมด (โดยประมาณ) ใช้โชว์/เทสต์
    public static var approximateVariety: Int {
        let fixed = Bank.standUp.count + Bank.onBreak.count + Bank.paused.count + Bank.random.count
            + Bank.morning.count + Bank.afternoon.count + Bank.evening.count + Bank.night.count + Bank.lateNight.count
            + Bank.viewLines.values.map(\.count).reduce(0, +)
        let combos = Bank.openers.count * Bank.thoughts.count * (1 + Bank.closers.count)
            + Bank.foodTemplates.count * Bank.foods.count
            + Bank.activityTemplates.count * Bank.activities.count
            + Bank.standUpTemplates.count * Bank.stretches.count
            + Bank.breakTemplates.count * Bank.drinks.count
        return fixed + combos
    }
}
