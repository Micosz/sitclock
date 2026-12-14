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

    // เกมแต่งห้อง + เพื่อนร่วมห้อง
    @Published private(set) var room: RoomState
    @Published private(set) var roommateLine: String = ""
    /// เหรียญที่เพิ่งได้ (โชว์ +10 แป๊บนึง)
    @Published private(set) var lastReward: (amount: Int, at: Date)? = nil
    /// โหมดแต่งห้องบนหน้าหลัก (⌘E) และช่องที่เลือกอยู่
    @Published var editingRoom = false {
        didSet { if !editingRoom { editingSlot = nil } }
    }
    @Published var editingSlot: RoomSlot? = nil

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
    private var rewards = Rewards()
    private var chatter = Chatter()
    private var nextLineAt = Date.distantPast

    init(defaults: UserDefaults? = .standard, now: Date = Date()) {
        self.defaults = defaults
        self.now = now
        session = SitSession(rules: Self.loadRules(defaults), now: now)
        stats = DailyStats(store: defaults, now: now)
        room = RoomState.load(defaults?.data(forKey: Pref.room))
        checklistItems = defaults?.stringArray(forKey: Pref.checklist) ?? SitConfig.defaultChecklist
        alertSound = defaults?.object(forKey: Pref.alertSound) as? Bool ?? true
        hotKeyEnabled = defaults?.object(forKey: Pref.hotKey) as? Bool ?? true
        launchAtLogin = defaults == nil ? false : LoginItem.isEnabled

        // ธีมประเทศเดิม (ไทย ญี่ปุ่น เกาหลี ฝรั่งเศส) กลายเป็นประเทศของห้อง และการ์ดใช้สี "ตามประเทศ"
        if let theme = defaults?.string(forKey: Pref.theme), let cc = CountryCatalog.legacyThemes[theme] {
            room.chooseCountry(cc)
            defaults?.set(Theme.countryID, forKey: Pref.theme)
            saveRoom()
        }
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

    // MARK: เกมแต่งห้อง

    @discardableResult
    func buy(_ id: String) -> RoomState.BuyResult {
        let r = room.buy(id)
        if r == .bought { saveRoom() }
        return r
    }

    func equip(_ id: String) { if room.equip(id) { saveRoom() } }
    /// คลิกม่าน ไฟ หน้าต่าง โคมไฟ
    func toggle(_ t: RoomToggle) { room.toggle(t); saveRoom() }
    /// เลือกประเทศ (ฟรี) = เปลี่ยนวิวและได้ชุดตั้งต้นของประเทศนั้น
    func chooseCountry(_ id: String) { if room.chooseCountry(id) { saveRoom() } }

    /// เปิด/ปิดโหมดแต่งห้อง ถ้าหน้าหลักปิดอยู่ให้เปิดขึ้นมาก่อน
    func toggleRoomEditing(open: () -> Void) {
        if !editingRoom {
            open()   // หน้าต่าง Window มีได้อันเดียว: เปิดอยู่แล้วก็แค่ดึงขึ้นมาหน้าสุด
            NSApp.activate(ignoringOtherApps: true)
        }
        editingRoom.toggle()
    }
    func clearSlot(_ slot: RoomSlot) { room.clear(slot); saveRoom() }

    private func earn(_ coins: Int, at date: Date) {
        guard coins > 0 else { return }
        room.earn(coins)
        lastReward = (coins, date)
        saveRoom()
    }

    private func saveRoom() {
        if let data = try? JSONEncoder().encode(room) { defaults?.set(data, forKey: Pref.room) }
    }

    /// เพื่อนร่วมห้องพูดประโยคใหม่ทุก 25–45 วินาที หรือทันทีเมื่อสถานะเปลี่ยน
    private func updateChatter(at date: Date, phaseChanged: Bool) {
        guard phaseChanged || date >= nextLineAt else { return }
        let hour = Calendar.current.component(.hour, from: date)
        let ctx = ChatContext(phase: session.phase, hour: hour, viewID: room.viewID,
                              sittingMinutes: Int(session.sittingElapsed(at: date) / 60), breaksToday: stats.breaks)
        roommateLine = chatter.line(for: ctx)
        nextLineAt = date.addingTimeInterval(TimeInterval(Int.random(in: 25...45)))
    }

    /// ให้พูดประโยคใหม่ทันที (กดที่ตัวละคร)
    func pokeRoommate() { nextLineAt = .distantPast; updateChatter(at: Date(), phaseChanged: false) }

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
        // เช็กลิสต์ครบไหม ต้องดูก่อนเริ่มรอบใหม่ (รอบใหม่จะล้างเช็กลิสต์)
        checklistDoneAtBreak = event == .backToSeat && checklistComplete
        let before = session.phase
        for effect in session.handle(event, at: current) { perform(effect, at: current) }
        updateChatter(at: current, phaseChanged: session.phase != before)
    }

    private var checklistDoneAtBreak = false
    private var checklistComplete: Bool {
        let items = checklistItems.indices.filter { !checklistItems[$0].trimmingCharacters(in: .whitespaces).isEmpty }
        return !items.isEmpty && items.allSatisfy { session.checked.contains($0) }
    }

    private func perform(_ effect: SitEffect, at current: Date) {
        switch effect {
        case .alert:              alerter.alert(minutes: session.durationMinutes, checklist: checklistItems, sound: alertSound)
        case .requestAttention:   NSApp.requestUserAttention(.informationalRequest)
        case .clearNotifications: alerter.clear()
        case .breakCounted:
            stats.countBreak(at: current)
            earn(Rewards.forBreak(checklistDone: checklistDoneAtBreak), at: current)
        case .sat(let seconds):
            stats.addSitting(seconds, at: current)
            earn(rewards.addSitting(seconds), at: current)
        }
    }

    // MARK: โหมดพรีวิว (ใช้สร้างภาพหน้าจอสำหรับ README ไม่แตะ UserDefaults)

    static func preview(_ phase: SitPhase, remaining: TimeInterval = 17 * 60 + 24,
                        breaks: Int = 3, sitting: TimeInterval = 2 * 3600 + 10 * 60,
                        room: RoomState? = nil, at date: Date) -> SitTimer {
        let t = SitTimer(defaults: nil, now: date)
        t.session = .snapshot(phase, remaining: remaining, at: date)
        t.stats = .sample(breaks: breaks, sitting: sitting, at: date)
        if let room { t.room = room }
        var c = Chatter(seed: UInt64(date.timeIntervalSinceReferenceDate))
        let hour = Calendar(identifier: .gregorian).component(.hour, from: date)
        t.roommateLine = c.line(for: ChatContext(phase: phase, hour: hour, viewID: t.room.viewID, sittingMinutes: 22, breaksToday: breaks))
        return t
    }
}
