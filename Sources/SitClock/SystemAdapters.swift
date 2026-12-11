// ส่วนที่ต่อกับระบบ macOS แยกเป็นชิ้นเล็กๆ ชิ้นละหน้าที่เดียว
// PresenceMonitor: ผู้ใช้อยู่หน้าจอไหม  ·  Alerter: ส่ง/ล้างการเตือน  ·  GlobalHotKey: ⌃⌥S

import AppKit
import Carbon.HIToolbox
import UserNotifications
import SitCore

/// ตรวจจับ sleep / จอดับ / ล็อกจอ แล้วบอกแค่ "กลับมาหลังหายไปกี่วินาที"
final class PresenceMonitor {
    /// ตอนนี้ไม่อยู่หน้าจอ (หลับ จอดับ หรือล็อก อย่างใดอย่างหนึ่ง)
    var isAway: Bool { !reasons.isEmpty }
    /// เรียกเมื่อกลับมาครบทุกเงื่อนไข (ตื่น + จอติด + ปลดล็อก)
    var onReturn: (TimeInterval) -> Void = { _ in }

    private var reasons = Set<String>()
    private var awaySince: Date?
    private var tokens: [(NotificationCenter, NSObjectProtocol)] = []

    func start() {
        let ws = NSWorkspace.shared.notificationCenter
        let dnc = DistributedNotificationCenter.default()
        let pairs: [(NotificationCenter, Notification.Name, Notification.Name, String)] = [
            (ws, NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification, "sleep"),
            (ws, NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification, "display"),
            (dnc, .init("com.apple.screenIsLocked"), .init("com.apple.screenIsUnlocked"), "lock"),
        ]
        for (center, goName, backName, reason) in pairs {
            tokens.append((center, center.addObserver(forName: goName, object: nil, queue: .main) { [weak self] _ in self?.away(reason) }))
            tokens.append((center, center.addObserver(forName: backName, object: nil, queue: .main) { [weak self] _ in self?.back(reason) }))
        }
    }

    deinit { tokens.forEach { $0.0.removeObserver($0.1) } }

    private func away(_ reason: String) {
        if awaySince == nil { awaySince = Date() }
        reasons.insert(reason)
    }

    private func back(_ reason: String) {
        reasons.remove(reason)
        guard reasons.isEmpty, let since = awaySince else { return }
        awaySince = nil
        onReturn(Date().timeIntervalSince(since))
    }
}

/// ส่งการเตือนให้ลุก (notification ของระบบ หรือ AppleScript ถ้าไม่ได้รับอนุญาต)
final class Alerter: NSObject, UNUserNotificationCenterDelegate {
    enum Response { case acknowledge, backToSeat }
    /// ผู้ใช้กดปุ่มบน notification
    var onResponse: (Response) -> Void = { _ in }

    private var allowed = false
    private static let category = "STAND"

    func start() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let ack = UNNotificationAction(identifier: "ACK", title: "รับทราบ ✋", options: [])
        let back = UNNotificationAction(identifier: "BACK", title: "กลับมานั่งแล้ว ▶️", options: [])
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.category, actions: [ack, back], intentIdentifiers: [], options: [])
        ])
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async { self.allowed = granted }
        }
    }

    func alert(minutes: Int, checklist: [String], sound: Bool) {
        let body = SitConfig.alertMessage(checklist: checklist)
        guard allowed else { return fallback(body, sound: sound) }
        let c = UNMutableNotificationContent()
        c.title = "🚶 นั่งครบ \(minutes) นาทีแล้ว"
        c.body = body
        c.sound = sound ? .default : nil
        c.categoryIdentifier = Self.category
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil))
    }

    func clear() {
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
    }

    /// สำรอง: ไม่ได้อนุญาต notification → ใช้ AppleScript (ข้อความส่งเป็น argument ไม่ต่อเข้าไปในสคริปต์)
    private func fallback(_ body: String, sound: Bool) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        let show = sound ? "display notification (item 1 of argv) with title \"SitClock\" sound name \"Glass\""
                         : "display notification (item 1 of argv) with title \"SitClock\""
        p.arguments = ["-e", "on run argv", "-e", show, "-e", "end run", body]
        try? p.run()
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let r: Response = response.actionIdentifier == "BACK" ? .backToSeat : .acknowledge
        DispatchQueue.main.async { self.onResponse(r) }
        completionHandler()
    }
}

/// คีย์ลัด global ⌃⌥S (Carbon — ไม่ต้องขอสิทธิ์ Accessibility)
final class GlobalHotKey {
    // callback ของ Carbon เป็นแบบ C จับ context ไม่ได้ จึงเก็บ action ไว้ที่ static
    private static var action: (() -> Void)?
    private var ref: EventHotKeyRef?
    private var handler: EventHandlerRef?

    init(onPress: @escaping () -> Void) {
        Self.action = onPress
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { GlobalHotKey.action?() }
            return noErr
        }, 1, &spec, nil, &handler)

        let id = EventHotKeyID(signature: OSType(0x5349_5443), id: 1) // 'SITC'
        let status = RegisterEventHotKey(UInt32(kVK_ANSI_S), UInt32(controlKey | optionKey),
                                         id, GetApplicationEventTarget(), 0, &ref)
        if status != noErr { NSLog("SitClock: ลงทะเบียน ⌃⌥S ไม่สำเร็จ (\(status))") }
    }

    deinit {
        if let ref { UnregisterEventHotKey(ref) }
        if let handler { RemoveEventHandler(handler) }
    }
}

/// เปิดเองตอน login ผ่าน LaunchAgent (ไฟล์เดียวกับที่ scripts/install.sh สร้าง)
/// ปิด = ลบไฟล์ มีผลตั้งแต่ login ครั้งหน้า ตัวที่เปิดอยู่ตอนนี้ไม่ถูกปิด
enum LoginItem {
    static let label = "io.github.micosz.sitclock"

    static var plistURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }

    static var isEnabled: Bool { FileManager.default.fileExists(atPath: plistURL.path) }

    static func setEnabled(_ on: Bool) throws {
        let fm = FileManager.default
        guard on else {
            if isEnabled { try fm.removeItem(at: plistURL) }
            return
        }
        guard let exe = Bundle.main.executablePath else { return }
        let plist: [String: Any] = [
            "Label": label,
            "ProgramArguments": [exe],
            "RunAtLoad": true,
            "KeepAlive": ["SuccessfulExit": false],   // เปิดใหม่ถ้าแครช แต่ไม่เปิดถ้ากดออกเอง
            "ProcessType": "Interactive",
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        try fm.createDirectory(at: plistURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: plistURL, options: .atomic)
    }
}
