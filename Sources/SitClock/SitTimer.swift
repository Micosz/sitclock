// SitTimer — ต่อสายระหว่างกฎการนั่ง (SitSession) กับระบบจริง
// เปลี่ยนสิ่งที่เกิดในระบบเป็น SitEvent แล้วทำตาม SitEffect ที่ได้กลับมา

import AppKit
import Combine
import SitCore

final class SitTimer: ObservableObject {
    static let shared = SitTimer()

    @Published private(set) var session: SitSession
    @Published private(set) var stats: DailyStats
    @Published private(set) var now: Date

    private let defaults: UserDefaults?
    private let presence = PresenceMonitor()
    private let alerter = Alerter()
    private var hotKey: GlobalHotKey?
    private var ticker: Timer?

    init(defaults: UserDefaults? = .standard, now: Date = Date()) {
        self.defaults = defaults
        self.now = now
        let saved = defaults?.integer(forKey: Pref.duration) ?? 0
        session = SitSession(durationMinutes: saved, now: now)
        stats = DailyStats(store: defaults, now: now)
    }

    // MARK: ค่าที่ UI ใช้

    var phase: SitPhase { session.phase }
    var remaining: TimeInterval { session.remaining(at: now) }
    var sittingElapsed: TimeInterval { session.sittingElapsed(at: now) }
    var progress: Double { session.progress(at: now) }
    var breakElapsed: TimeInterval { session.breakElapsed(at: now) }
    var nextAlertIn: TimeInterval { session.nextAlertIn(at: now) }
    var isAlerting: Bool { session.isAlerting }
    var menuTitle: String { session.menuTitle(at: now) }
    var breaksToday: Int { stats.breaks }
    var sittingToday: TimeInterval { stats.sitting }

    var checklist: [Bool] {
        get { session.checklist }
        set { session.checklist = newValue }
    }

    var durationMinutes: Int {
        get { session.durationMinutes }
        set {
            send(.setDuration(minutes: newValue))
            defaults?.set(session.durationMinutes, forKey: Pref.duration)
        }
    }

    // MARK: การกระทำของผู้ใช้

    func backToSeat() { send(.backToSeat) }
    func acknowledge() { send(.acknowledge) }
    func togglePause() { send(.togglePause) }
    func reset() { send(.reset) }

    // MARK: เริ่มทำงาน

    func start() {
        guard ticker == nil else { return }
        alerter.onResponse = { [weak self] r in
            self?.send(r == .backToSeat ? .backToSeat : .acknowledge)
        }
        alerter.start()
        presence.onReturn = { [weak self] seconds in self?.send(.returned(after: seconds)) }
        presence.start()
        hotKey = GlobalHotKey { [weak self] in self?.backToSeat() }

        // tick ให้ตรงขอบวินาที นาฬิกาจะได้เปลี่ยนพร้อมนาฬิการะบบ
        let first = Date(timeIntervalSince1970: ceil(Date().timeIntervalSince1970))
        let t = Timer(fire: first, interval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.send(.tick(away: self.presence.isAway))
        }
        t.tolerance = 0.03
        RunLoop.main.add(t, forMode: .common)
        ticker = t
    }

    /// บันทึกสถิติก่อนปิดแอป
    func stop() { stats.save(at: Date()) }

    private func send(_ event: SitEvent) {
        let current = Date()
        now = current
        stats.rollOver(at: current)
        for effect in session.handle(event, at: current) { perform(effect, at: current) }
    }

    private func perform(_ effect: SitEffect, at current: Date) {
        switch effect {
        case .alert:              alerter.alert(minutes: session.durationMinutes)
        case .requestAttention:   NSApp.requestUserAttention(.informationalRequest)
        case .clearNotifications: alerter.clear()
        case .breakCounted:       stats.countBreak(at: current)
        case .sat(let seconds):   stats.addSitting(seconds, at: current)
        }
    }

    // MARK: โหมดพรีวิว (ใช้สร้างภาพหน้าจอสำหรับ README ไม่แตะ UserDefaults)

    static func preview(_ phase: SitPhase, remaining: TimeInterval = 17 * 60 + 24,
                        breaks: Int = 3, sitting: TimeInterval = 2 * 3600 + 10 * 60,
                        at date: Date) -> SitTimer {
        let t = SitTimer(defaults: nil, now: date)
        t.session = .snapshot(phase, remaining: remaining, at: date)
        t.stats = .sample(breaks: breaks, sitting: sitting, at: date)
        return t
    }
}
