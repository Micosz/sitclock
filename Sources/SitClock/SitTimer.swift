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

    // ค่าตั้งที่ปรับได้ในหน้าตั้งค่า (บันทึกทันทีที่เปลี่ยน)
    @Published var checklistItems: [String] {
        didSet { defaults?.set(checklistItems, forKey: Pref.checklist) }
    }
    @Published var alertSound: Bool {
        didSet { defaults?.set(alertSound, forKey: Pref.alertSound) }
    }
    @Published var hotKeyEnabled: Bool {
        didSet {
            defaults?.set(hotKeyEnabled, forKey: Pref.hotKey)
            if ticker != nil { updateHotKey() }
        }
    }
    @Published var launchAtLogin: Bool {
        didSet {
            guard launchAtLogin != oldValue, !restoringLogin else { return }
            do { try LoginItem.setEnabled(launchAtLogin) } catch {
                NSLog("SitClock: ตั้งค่าเปิดตอน login ไม่สำเร็จ (\(error))")
                restoringLogin = true
                launchAtLogin = oldValue
                restoringLogin = false
            }
        }
    }

    private let defaults: UserDefaults?
    private let presence = PresenceMonitor()
    private let alerter = Alerter()
    private var hotKey: GlobalHotKey?
    private var ticker: Timer?
    private var restoringLogin = false

    init(defaults: UserDefaults? = .standard, now: Date = Date()) {
        self.defaults = defaults
        self.now = now
        session = SitSession(rules: Self.loadRules(defaults), now: now)
        stats = DailyStats(store: defaults, now: now)
        checklistItems = defaults?.stringArray(forKey: Pref.checklist) ?? SitConfig.defaultChecklist
        alertSound = defaults?.object(forKey: Pref.alertSound) as? Bool ?? true
        hotKeyEnabled = defaults?.object(forKey: Pref.hotKey) as? Bool ?? true
        launchAtLogin = defaults == nil ? false : LoginItem.isEnabled
    }

    private static func loadRules(_ d: UserDefaults?) -> SitRules {
        let std = SitRules.standard
        func int(_ key: String, _ fallback: Int) -> Int { (d?.object(forKey: key) as? Int) ?? fallback }
        return SitRules(sitMinutes: int(Pref.duration, std.sitMinutes),
                        repeatMinutes: int(Pref.repeatMinutes, std.repeatMinutes),
                        awayMinutes: int(Pref.awayMinutes, std.awayMinutes))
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

    var durationMinutes: Int { session.durationMinutes }
    var canStandUpNow: Bool { phase == .sitting || phase == .paused }

    func isChecked(_ i: Int) -> Bool { session.checked.contains(i) }
    func toggleCheck(_ i: Int) { session.toggleCheck(i) }

    /// กฎการนั่ง: แก้ที่นี่ = ส่งเข้า SitSession และบันทึก
    var rules: SitRules {
        get { session.rules }
        set {
            send(.setRules(newValue))
            defaults?.set(newValue.sitMinutes, forKey: Pref.duration)
            defaults?.set(newValue.repeatMinutes, forKey: Pref.repeatMinutes)
            defaults?.set(newValue.awayMinutes, forKey: Pref.awayMinutes)
        }
    }

    /// คืนค่าตั้งของการนั่งและเช็กลิสต์เป็นค่าเริ่มต้น
    func restoreDefaults() {
        rules = .standard
        checklistItems = SitConfig.defaultChecklist
        alertSound = true
    }

    /// ส่งการแจ้งเตือนตัวอย่าง (ปุ่มในหน้าตั้งค่า)
    func testAlert() { alerter.alert(minutes: durationMinutes, checklist: checklistItems, sound: alertSound) }

    // MARK: การกระทำของผู้ใช้

    func backToSeat() { send(.backToSeat) }
    func acknowledge() { send(.acknowledge) }
    func togglePause() { send(.togglePause) }
    func reset() { send(.reset) }
    func standUpNow() { send(.standUpNow) }

    // MARK: เริ่มทำงาน

    func start() {
        guard ticker == nil else { return }
        alerter.onResponse = { [weak self] r in
            self?.send(r == .backToSeat ? .backToSeat : .acknowledge)
        }
        alerter.start()
        presence.onReturn = { [weak self] seconds in self?.send(.returned(after: seconds)) }
        presence.start()
        updateHotKey()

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

    private func updateHotKey() {
        if hotKeyEnabled, hotKey == nil {
            hotKey = GlobalHotKey { [weak self] in self?.backToSeat() }
        } else if !hotKeyEnabled {
            hotKey = nil
        }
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
        case .alert:              alerter.alert(minutes: session.durationMinutes, checklist: checklistItems, sound: alertSound)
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
