// SitClockApp — จุดเริ่มต้นของแอป: หน้าต่างนาฬิกา + ไอคอนบน menu bar

import SwiftUI
import SitCore

@main
struct SitClockApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var sit = SitTimer.shared

    var body: some Scene {
        // หน้าต่างนาฬิกาหลัก
        Window("SitClock", id: "main") {
            ClockView().environmentObject(sit)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 760, height: 460)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("การนั่ง") {
                Button("กลับมานั่งแล้ว") { sit.backToSeat() }
                    .keyboardShortcut("s", modifiers: [.control, .option])
                Button("รับทราบ กำลังลุก") { sit.acknowledge() }
                    .disabled(sit.phase != .standUp)
                Button(sit.phase == .paused ? "ทำต่อ" : "พักชั่วคราว") { sit.togglePause() }
                    .keyboardShortcut("p")
                    .disabled(sit.isAlerting)
                Button("รีเซ็ต") { sit.reset() }
                    .keyboardShortcut("r")
            }
        }

        // ตัวนับบน menu bar (ปิดหน้าต่างไปแล้วก็ยังทำงาน)
        MenuBarExtra {
            MenuBarContent().environmentObject(sit)
        } label: {
            Text(sit.menuTitle)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // โหมดสร้างภาพพรีวิว: SitClock --render-preview <โฟลเดอร์>
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--render-preview"), i + 1 < args.count {
            MainActor.assumeIsolated { PreviewRenderer.run(outputDir: args[i + 1]) }
            exit(0)
        }
        SitTimer.shared.start()
    }

    func applicationWillTerminate(_ notification: Notification) { SitTimer.shared.stop() }

    // ปิดหน้าต่างแล้วแอปยังอยู่ (เตือนผ่าน menu bar ต่อ)
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

/// เมนูที่เปิดจากไอคอนบน menu bar
struct MenuBarContent: View {
    @EnvironmentObject private var sit: SitTimer
    @Environment(\.openWindow) private var openWindow

    private var status: String {
        switch sit.phase {
        case .sitting: return "นั่งต่อได้อีก \(Fmt.mmss(sit.remaining))"
        case .paused:  return "หยุดไว้ชั่วคราว"
        case .standUp: return "หมดเวลาแล้ว — ลุกได้เลย!"
        case .onBreak: return "กำลังพัก \(Fmt.mmss(sit.breakElapsed))"
        }
    }

    var body: some View {
        Text(status)
        Text("วันนี้ลุก \(sit.breaksToday) ครั้ง · นั่งรวม \(Fmt.hoursMinutes(sit.sittingToday))")
        Divider()
        Button("เปิดนาฬิกา") {
            openWindow(id: "main")
            NSApp.activate(ignoringOtherApps: true)
        }
        Divider()
        if sit.phase == .standUp {
            Button("รับทราบ กำลังลุก ✋") { sit.acknowledge() }
        }
        Button("กลับมานั่งแล้ว ▶️") { sit.backToSeat() }
            .keyboardShortcut("s", modifiers: [.control, .option])
        Button(sit.phase == .paused ? "ทำต่อ ▶︎" : "พักชั่วคราว ⏸") { sit.togglePause() }
            .disabled(sit.isAlerting)
        Button("รีเซ็ต") { sit.reset() }
        Divider()
        Picker("นั่งรอบละ", selection: $sit.durationMinutes) {
            ForEach(SitConfig.durationChoices, id: \.self) { Text("\($0) นาที").tag($0) }
        }
        Divider()
        Button("ออกจาก SitClock") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
