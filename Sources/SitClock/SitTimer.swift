// SitTimer — หัวใจของแอป: นับเวลานั่ง, เตือนให้ลุก, จำสถิติรายวัน
// ตรวจจับ sleep/ล็อกจอ, คีย์ลัด global ⌃⌥S และส่ง notification

import SwiftUI
import Combine
import UserNotifications
import Carbon.HIToolbox

/// สถานะของการนั่ง
enum SitPhase: Equatable {
    case sitting   // กำลังนั่ง นับถอยหลังอยู่
    case paused    // หยุดชั่วคราว
    case standUp   // หมดเวลา! กำลังเตือน (ซ้ำทุก 5 นาที)
    case onBreak   // รับทราบแล้ว กำลังพัก
}

/// ค่าคงที่ของแอป
enum SitConfig {
    static let durationChoices = [25, 30, 40, 50]
    static let defaultMinutes = 40
    static let repeatAlert: TimeInterval = 5 * 60    // เตือนซ้ำทุก 5 นาที
    static let awayThreshold: TimeInterval = 5 * 60  // หายไปเกิน 5 นาที = ลุกแล้ว
    static let alertMessage = "ถึงเวลาลุกแล้ว! ยืดตัว บีบสะบัก 10 ครั้ง เดินสัก 3–5 นาที"
    static let checklist = ["ยืดตัว", "บีบสะบัก 10 ครั้ง", "เดิน 3–5 นาที"]
}

// Carbon hotkey ต้องใช้ callback แบบ C จึงเก็บ action ไว้เป็น global
private var hotKeyAction: (() -> Void)?

final class SitTimer: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = SitTimer()

    // MARK: สถานะที่ UI ใช้
    @Published private(set) var phase: SitPhase = .sitting
    @Published private(set) var now = Date()
    @Published private(set) var breaksToday = 0
    @Published private(set) var sittingToday: TimeInterval = 0
    @Published var checklist = Array(repeating: false, count: SitConfig.checklist.count)
    @Published var durationMinutes: Int {
        didSet {
            UserDefaults.standard.set(durationMinutes, forKey: Keys.duration)
            durationChanged()
        }
    }

    private(set) var endDate = Date()
    private(set) var breakStarted = Date()
    private(set) var nextAlert = Date()
    private var pausedRemaining: TimeInterval = 0

    private var awayReasons = Set<String>()
    private var awaySince: Date?
    private var lastTick = Date()
    private var ticker: Timer?
    private var hotKeyRef: EventHotKeyRef?
    private var notificationsAllowed = false
    private var started = false

    private enum Keys {
        static let duration = "durationMinutes"
        static let statsDay = "statsDay"
        static let breaks = "breaksToday"
        static let sitting = "sittingToday"
    }

    override init() {
        let saved = UserDefaults.standard.integer(forKey: Keys.duration)
        durationMinutes = SitConfig.durationChoices.contains(saved) ? saved : SitConfig.defaultMinutes
        super.init()
        loadStats()
        endDate = Date().addingTimeInterval(fullDuration)
    }

    // MARK: ค่าที่คำนวณได้

    var fullDuration: TimeInterval { TimeInterval(durationMinutes * 60) }

    /// เวลาที่เหลือก่อนต้องลุก
    var remaining: TimeInterval {
        switch phase {
        case .sitting: return max(0, endDate.timeIntervalSince(now))
        case .paused:  return pausedRemaining
        default:       return 0
        }
    }

    /// นั่งมาแล้วกี่วินาทีในรอบนี้
    var sittingElapsed: TimeInterval { fullDuration - remaining }

    /// ความคืบหน้า 0...1
    var progress: Double { min(1, max(0, sittingElapsed / fullDuration)) }

    var breakElapsed: TimeInterval { max(0, now.timeIntervalSince(breakStarted)) }
    var nextAlertIn: TimeInterval { max(0, nextAlert.timeIntervalSince(now)) }
    var isAlerting: Bool { phase == .standUp || phase == .onBreak }

    /// ข้อความบน menu bar
    var menuTitle: String {
        switch phase {
        case .sitting: return "🪑 \(Fmt.mmss(remaining))"
        case .paused:  return "🪑 \(Fmt.mmss(remaining)) ⏸"
        case .standUp: return "🚶 ลุก!"
        case .onBreak: return "🚶 พัก \(Fmt.mmss(breakElapsed))"
        }
    }

    // MARK: เริ่มทำงาน

    func start() {
        guard !started else { return }
        started = true
        setupNotifications()
        watchSleepAndLock()
        registerHotKey()

        // tick ให้ตรงขอบวินาที นาฬิกาจะได้เปลี่ยนพร้อมนาฬิการะบบ
        let first = Date(timeIntervalSince1970: ceil(Date().timeIntervalSince1970))
        let t = Timer(fire: first, interval: 1, repeats: true) { [weak self] _ in self?.tick() }
        t.tolerance = 0.03
        RunLoop.main.add(t, forMode: .common)
        ticker = t
        lastTick = Date()
    }

    private func tick() {
        let current = Date()
        let delta = current.timeIntervalSince(lastTick)
        lastTick = current
        now = current
        rollOverDayIfNeeded()

        let isAway = !awayReasons.isEmpty

        // สะสมเวลานั่งของวันนี้ (นับเฉพาะตอนอยู่หน้าจอจริง)
        if phase == .sitting, !isAway, delta < 5 {
            sittingToday += delta
            if Int(current.timeIntervalSince1970) % 15 == 0 { saveStats() }
        }

        switch phase {
        case .sitting where current >= endDate:
            enterStandUp(silent: isAway)
        case .standUp where current >= nextAlert:
            nextAlert = current.addingTimeInterval(SitConfig.repeatAlert)
            if !isAway { sendAlert() }
        default:
            break
        }
    }

    // MARK: การกระทำของผู้ใช้

    /// "กลับมานั่งแล้ว" → เริ่มรอบใหม่ (ถ้ามาจากช่วงพัก นับเป็นการลุก 1 ครั้ง)
    func backToSeat() {
        if isAlerting { countBreak() }
        startRound()
    }

    /// "รับทราบ" → หยุดเตือนซ้ำ เข้าสู่ช่วงพัก
    func acknowledge() {
        guard phase == .standUp else { return }
        phase = .onBreak
        clearNotifications()
    }

    func togglePause() {
        switch phase {
        case .sitting:
            pausedRemaining = remaining
            phase = .paused
        case .paused:
            endDate = Date().addingTimeInterval(pausedRemaining)
            phase = .sitting
        default:
            break
        }
    }

    /// รีเซ็ต = เวลาเต็ม แล้วหยุดรอ
    func reset() {
        pausedRemaining = fullDuration
        phase = .paused
        clearNotifications()
    }

    private func startRound() {
        phase = .sitting
        endDate = Date().addingTimeInterval(fullDuration)
        now = Date()
        checklist = Array(repeating: false, count: SitConfig.checklist.count)
        clearNotifications()
    }

    private func enterStandUp(silent: Bool) {
        phase = .standUp
        breakStarted = now
        nextAlert = now.addingTimeInterval(SitConfig.repeatAlert)
        if !silent {
            sendAlert()
            NSApp.requestUserAttention(.informationalRequest)
        }
    }

    private func durationChanged() {
        switch phase {
        case .sitting: startRound()
        case .paused:  pausedRemaining = fullDuration
        default:       break
        }
    }

    // MARK: สถิติรายวัน

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private func loadStats() {
        let d = UserDefaults.standard
        if d.string(forKey: Keys.statsDay) == Self.dayFormatter.string(from: Date()) {
            breaksToday = d.integer(forKey: Keys.breaks)
            sittingToday = d.double(forKey: Keys.sitting)
        }
    }

    private func saveStats() {
        let d = UserDefaults.standard
        d.set(Self.dayFormatter.string(from: now), forKey: Keys.statsDay)
        d.set(breaksToday, forKey: Keys.breaks)
        d.set(sittingToday, forKey: Keys.sitting)
    }

    private func rollOverDayIfNeeded() {
        let today = Self.dayFormatter.string(from: now)
        if UserDefaults.standard.string(forKey: Keys.statsDay) != today {
            breaksToday = 0
            sittingToday = 0
            saveStats()
        }
    }

    private func countBreak() {
        breaksToday += 1
        saveStats()
    }

    // MARK: คีย์ลัด global ⌃⌥S (Carbon — ไม่ต้องขอสิทธิ์ Accessibility)

    private func registerHotKey() {
        hotKeyAction = { [weak self] in self?.backToSeat() }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { hotKeyAction?() }
            return noErr
        }, 1, &spec, nil, nil)

        let id = EventHotKeyID(signature: OSType(0x5349_5443), id: 1) // 'SITC'
        let status = RegisterEventHotKey(UInt32(kVK_ANSI_S), UInt32(controlKey | optionKey),
                                         id, GetApplicationEventTarget(), 0, &hotKeyRef)
        if status != noErr { NSLog("SitClock: ลงทะเบียน ⌃⌥S ไม่สำเร็จ (\(status))") }
    }

    // MARK: ตรวจจับ sleep / จอดับ / ล็อกจอ

    private func watchSleepAndLock() {
        let ws = NSWorkspace.shared.notificationCenter
        let pairs: [(Notification.Name, Notification.Name, String)] = [
            (NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification, "sleep"),
            (NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification, "display"),
        ]
        for (goName, backName, reason) in pairs {
            ws.addObserver(forName: goName, object: nil, queue: .main) { [weak self] _ in self?.away(reason) }
            ws.addObserver(forName: backName, object: nil, queue: .main) { [weak self] _ in self?.back(reason) }
        }
        let dnc = DistributedNotificationCenter.default()
        dnc.addObserver(forName: .init("com.apple.screenIsLocked"), object: nil, queue: .main) { [weak self] _ in self?.away("lock") }
        dnc.addObserver(forName: .init("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in self?.back("lock") }
    }

    private func away(_ reason: String) {
        if awaySince == nil { awaySince = Date() }
        awayReasons.insert(reason)
    }

    /// กลับมาครบทุกเงื่อนไข (ตื่น + จอติด + ปลดล็อก) แล้วค่อยตัดสิน
    private func back(_ reason: String) {
        awayReasons.remove(reason)
        guard awayReasons.isEmpty, let since = awaySince else { return }
        awaySince = nil
        lastTick = Date()

        guard Date().timeIntervalSince(since) >= SitConfig.awayThreshold else { return }
        // หายไปเกิน 5 นาที = ลุกไปแล้ว
        countBreak()
        if phase == .paused { pausedRemaining = fullDuration } else { startRound() }
    }

    // MARK: Notification

    private func setupNotifications() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let ack = UNNotificationAction(identifier: "ACK", title: "รับทราบ ✋", options: [])
        let back = UNNotificationAction(identifier: "BACK", title: "กลับมานั่งแล้ว ▶️", options: [])
        center.setNotificationCategories([
            UNNotificationCategory(identifier: "STAND", actions: [ack, back], intentIdentifiers: [], options: [])
        ])
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async { self.notificationsAllowed = granted }
        }
    }

    private func sendAlert() {
        if notificationsAllowed {
            let c = UNMutableNotificationContent()
            c.title = "🚶 นั่งครบ \(durationMinutes) นาทีแล้ว"
            c.body = SitConfig.alertMessage
            c.sound = .default
            c.categoryIdentifier = "STAND"
            UNUserNotificationCenter.current().add(
                UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil))
        } else {
            // สำรอง: ถ้าไม่ได้อนุญาต notification ใช้ AppleScript แทน
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            p.arguments = ["-e", "display notification \"\(SitConfig.alertMessage)\" with title \"SitClock\" sound name \"Glass\""]
            try? p.run()
        }
    }

    private func clearNotifications() {
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let action = response.actionIdentifier
        DispatchQueue.main.async {
            if action == "BACK" { self.backToSeat() } else { self.acknowledge() }
        }
        completionHandler()
    }

    // MARK: โหมดพรีวิว (ใช้สร้างภาพหน้าจอสำหรับ README)

    static func preview(_ phase: SitPhase, remaining: TimeInterval = 17 * 60 + 24,
                        breaks: Int = 3, sitting: TimeInterval = 2 * 3600 + 10 * 60,
                        at date: Date) -> SitTimer {
        let t = SitTimer()
        t.now = date
        t.phase = phase
        t.endDate = date.addingTimeInterval(remaining)
        t.pausedRemaining = remaining
        t.breakStarted = date.addingTimeInterval(-133)
        t.nextAlert = date.addingTimeInterval(227)
        t.breaksToday = breaks
        t.sittingToday = sitting
        if phase == .onBreak { t.checklist = [true, true, false] }
        return t
    }
}

/// ตัวช่วยจัดรูปแบบเวลา
enum Fmt {
    static func mmss(_ t: TimeInterval) -> String {
        let s = max(0, Int(t.rounded(.up)))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    static func hoursMinutes(_ t: TimeInterval) -> String {
        let m = Int(t) / 60
        if m < 60 { return "\(m) นาที" }
        return m % 60 == 0 ? "\(m / 60) ชม." : "\(m / 60) ชม. \(m % 60) นาที"
    }
}
