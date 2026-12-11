// เทสต์ของ SitCore (ไม่ใช้ XCTest/swift-testing เพราะ Command Line Tools ไม่มี macro ของมัน)
// รัน: ./scripts/test.sh

import Foundation
import SitCore

var failures = 0
var count = 0

func check(_ cond: @autoclosure () -> Bool, _ name: String, line: Int = #line) {
    count += 1
    if !cond() { failures += 1; print("❌ \(name) (บรรทัด \(line))") }
}

let t0 = Date(timeIntervalSince1970: 1_800_000_000)
func at(_ s: TimeInterval) -> Date { t0.addingTimeInterval(s) }
let min = 60.0

// MARK: SitSession

do { // นั่งครบเวลา → standUp เตือน + เด้ง Dock
    var s = SitSession(durationMinutes: 25, now: t0)
    check(s.remaining(at: at(60)) == 24 * min, "เหลือ 24 นาทีหลังนั่ง 1 นาที")
    check(s.handle(.tick(away: false), at: at(25 * min - 1)).contains(.alert) == false, "ยังไม่เตือนก่อนครบ")
    let fx = s.handle(.tick(away: false), at: at(25 * min))
    check(s.phase == .standUp, "ครบเวลาแล้วเป็น standUp")
    check(fx.contains(.alert) && fx.contains(.requestAttention), "ครบเวลาแล้วเตือนและเด้ง Dock")
    check(s.progress(at: at(25 * min)) == 1, "progress เต็ม")
}

do { // ครบเวลาตอนจอล็อก → เปลี่ยนสถานะแต่ไม่ส่งเสียง
    var s = SitSession(durationMinutes: 25, now: t0)
    let fx = s.handle(.tick(away: true), at: at(25 * min))
    check(s.phase == .standUp && !fx.contains(.alert), "ครบเวลาตอนไม่อยู่ ไม่เตือน")
}

do { // เตือนซ้ำทุก 5 นาที
    var s = SitSession(durationMinutes: 25, now: t0)
    _ = s.handle(.tick(away: false), at: at(25 * min))
    check(!s.handle(.tick(away: false), at: at(29 * min)).contains(.alert), "ยังไม่ครบ 5 นาที ไม่เตือนซ้ำ")
    check(s.handle(.tick(away: false), at: at(30 * min)).contains(.alert), "ครบ 5 นาทีเตือนซ้ำ")
    check(s.nextAlertIn(at: at(31 * min)) == 4 * min, "รอบเตือนถัดไปอีก 4 นาที")
}

do { // รับทราบ → พัก หยุดเตือนซ้ำ
    var s = SitSession(durationMinutes: 25, now: t0)
    _ = s.handle(.tick(away: false), at: at(25 * min))
    check(s.handle(.acknowledge, at: at(26 * min)) == [.clearNotifications], "รับทราบแล้วล้างการเตือน")
    check(s.phase == .onBreak, "รับทราบแล้วเป็น onBreak")
    check(!s.handle(.tick(away: false), at: at(40 * min)).contains(.alert), "ช่วงพักไม่เตือนซ้ำ")
    check(s.breakElapsed(at: at(27 * min)) == 2 * min, "นับเวลาพักจากตอนหมดเวลา")
    check(s.menuTitle(at: at(27 * min)) == "🚶 พัก 02:00", "menu bar ตอนพัก")
}

do { // รับทราบตอนไม่ได้เตือน = ไม่มีผล
    var s = SitSession(now: t0)
    check(s.handle(.acknowledge, at: at(1)).isEmpty && s.phase == .sitting, "acknowledge ตอนนั่งไม่มีผล")
}

do { // กลับมานั่งระหว่างเตือน → นับการลุก + รอบใหม่ + ล้าง checklist
    var s = SitSession(durationMinutes: 25, now: t0)
    _ = s.handle(.tick(away: false), at: at(25 * min))
    s.checklist[0] = true
    let fx = s.handle(.backToSeat, at: at(28 * min))
    check(fx == [.breakCounted, .clearNotifications], "backToSeat จากช่วงเตือนนับการลุก")
    check(s.phase == .sitting && s.remaining(at: at(28 * min)) == 25 * min, "เริ่มรอบใหม่เต็มเวลา")
    check(s.checklist == [false, false, false], "checklist ถูกล้าง")
}

do { // กลับมานั่งระหว่างนั่งอยู่ → เริ่มรอบใหม่ ไม่นับการลุก
    var s = SitSession(durationMinutes: 25, now: t0)
    check(s.handle(.backToSeat, at: at(10 * min)) == [.clearNotifications], "backToSeat ตอนนั่งไม่นับการลุก")
    check(s.remaining(at: at(10 * min)) == 25 * min, "เริ่มนับใหม่")
}

do { // หยุดชั่วคราว / ทำต่อ
    var s = SitSession(durationMinutes: 25, now: t0)
    _ = s.handle(.togglePause, at: at(5 * min))
    check(s.phase == .paused, "หยุดชั่วคราว")
    check(s.remaining(at: at(60 * min)) == 20 * min, "เวลาไม่เดินตอนหยุด")
    check(s.menuTitle(at: at(60 * min)) == "🪑 20:00 ⏸", "menu bar ตอนหยุด")
    _ = s.handle(.togglePause, at: at(60 * min))
    check(s.phase == .sitting && s.remaining(at: at(61 * min)) == 19 * min, "ทำต่อจากเวลาที่เหลือ")
    check(s.handle(.tick(away: false), at: at(80 * min)).contains(.alert), "ทำต่อแล้วเตือนเมื่อครบ")
}

do { // หยุดชั่วคราวไม่มีผลตอนเตือน
    var s = SitSession(durationMinutes: 25, now: t0)
    _ = s.handle(.tick(away: false), at: at(25 * min))
    _ = s.handle(.togglePause, at: at(26 * min))
    check(s.phase == .standUp, "togglePause ตอนเตือนไม่มีผล")
}

do { // รีเซ็ต = เวลาเต็ม หยุดรอ
    var s = SitSession(durationMinutes: 30, now: t0)
    _ = s.handle(.tick(away: false), at: at(30 * min))
    check(s.handle(.reset, at: at(31 * min)) == [.clearNotifications], "reset ล้างการเตือน")
    check(s.phase == .paused && s.remaining(at: at(31 * min)) == 30 * min, "reset แล้วเวลาเต็ม หยุดรอ")
}

do { // เปลี่ยนความยาวรอบ
    var s = SitSession(durationMinutes: 40, now: t0)
    _ = s.handle(.setDuration(minutes: 25), at: at(10 * min))
    check(s.durationMinutes == 25 && s.remaining(at: at(10 * min)) == 25 * min, "เปลี่ยนตอนนั่ง = เริ่มรอบใหม่")
    _ = s.handle(.togglePause, at: at(11 * min))
    _ = s.handle(.setDuration(minutes: 50), at: at(12 * min))
    check(s.phase == .paused && s.remaining(at: at(12 * min)) == 50 * min, "เปลี่ยนตอนหยุด = เวลาเต็มแบบใหม่")
    check(s.handle(.setDuration(minutes: 7), at: at(13 * min)).isEmpty && s.durationMinutes == 50, "ไม่รับค่าที่ไม่อยู่ในตัวเลือก")
    check(SitSession(durationMinutes: 99, now: t0).durationMinutes == 40, "ค่าเริ่มต้นผิด → 40")
}

do { // หายไปนาน → นับว่าลุกแล้ว
    var s = SitSession(durationMinutes: 25, now: t0)
    check(s.handle(.returned(after: 4 * min), at: at(10 * min)).isEmpty, "หายไป 4 นาที ไม่นับ")
    check(s.remaining(at: at(10 * min)) == 15 * min, "หายไปสั้นๆ เวลาเดินต่อ")
    let fx = s.handle(.returned(after: 5 * min), at: at(20 * min))
    check(fx == [.breakCounted, .clearNotifications], "หายไป 5 นาที นับการลุก")
    check(s.remaining(at: at(20 * min)) == 25 * min, "หายไปนาน เริ่มรอบใหม่")
}

do { // หายไปนานตอนหยุดชั่วคราว → ยังหยุดอยู่ แต่เวลาเต็ม
    var s = SitSession(durationMinutes: 25, now: t0)
    _ = s.handle(.togglePause, at: at(10 * min))
    check(s.handle(.returned(after: 30 * min), at: at(50 * min)) == [.breakCounted], "หยุดอยู่แล้วหายไป นับการลุก")
    check(s.phase == .paused && s.remaining(at: at(50 * min)) == 25 * min, "ยังหยุดอยู่ เวลาเต็ม")
}

do { // นับเวลานั่งเฉพาะตอนอยู่หน้าจอ
    var s = SitSession(durationMinutes: 25, now: t0)
    check(s.handle(.tick(away: false), at: at(1)) == [.sat(1)], "tick ปกตินับเวลานั่ง")
    check(s.handle(.tick(away: true), at: at(2)).isEmpty, "ตอนไม่อยู่ไม่นับ")
    check(s.handle(.tick(away: false), at: at(60)).isEmpty, "ช่องว่างยาว (เครื่องหลับ) ไม่นับ")
    _ = s.handle(.togglePause, at: at(61))
    check(s.handle(.tick(away: false), at: at(62)).isEmpty, "ตอนหยุดไม่นับ")
}

// MARK: Fmt

check(Fmt.mmss(0.2) == "00:01" && Fmt.mmss(-3) == "00:00" && Fmt.mmss(605) == "10:05", "Fmt.mmss")
check(Fmt.hoursMinutes(59 * min) == "59 นาที" && Fmt.hoursMinutes(120 * min) == "2 ชม." && Fmt.hoursMinutes(130 * min) == "2 ชม. 10 นาที", "Fmt.hoursMinutes")

// MARK: DailyStats

do {
    let suite = "sitclock.checks.\(UUID().uuidString)"
    let store = UserDefaults(suiteName: suite)!
    defer { store.removePersistentDomain(forName: suite) }
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "Asia/Bangkok")!
    let noon = cal.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 12))!

    var st = DailyStats(store: store, now: noon, calendar: cal)
    st.countBreak(at: noon)
    st.addSitting(100, at: noon.addingTimeInterval(20))
    check(st.breaks == 1 && st.sitting == 100, "นับสถิติ")

    let reloaded = DailyStats(store: store, now: noon.addingTimeInterval(3600), calendar: cal)
    check(reloaded.breaks == 1 && reloaded.sitting == 100, "เปิดแอปใหม่วันเดียวกัน โหลดค่าเดิม")

    let tomorrow = DailyStats(store: store, now: noon.addingTimeInterval(86400), calendar: cal)
    check(tomorrow.breaks == 0 && tomorrow.sitting == 0, "เปิดแอปวันใหม่ เริ่มที่ 0")

    st.addSitting(5, at: cal.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 0, minute: 1))!)
    check(st.breaks == 0 && st.sitting == 5, "ข้ามเที่ยงคืนระหว่างเปิดอยู่ เริ่มนับใหม่")
    st.save(at: noon.addingTimeInterval(86400))

    var buddhist = Calendar(identifier: .buddhist)
    buddhist.timeZone = cal.timeZone
    let b = DailyStats(store: store, now: noon.addingTimeInterval(86400), calendar: buddhist)
    check(b.sitting == 5, "ปฏิทินพุทธใช้คีย์วันเดียวกับแบบสากล")
}

print(failures == 0 ? "✅ ผ่านทั้งหมด \(count) ข้อ" : "❌ ไม่ผ่าน \(failures)/\(count) ข้อ")
exit(failures == 0 ? 0 : 1)
