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
func session(_ minutes: Int, repeat r: Int = 5, away a: Int = 5) -> SitSession {
    SitSession(rules: SitRules(sitMinutes: minutes, repeatMinutes: r, awayMinutes: a), now: t0)
}

// MARK: SitSession

do { // นั่งครบเวลา → standUp เตือน + เด้ง Dock
    var s = session(25)
    check(s.remaining(at: at(60)) == 24 * min, "เหลือ 24 นาทีหลังนั่ง 1 นาที")
    check(s.handle(.tick(away: false), at: at(25 * min - 1)).contains(.alert) == false, "ยังไม่เตือนก่อนครบ")
    let fx = s.handle(.tick(away: false), at: at(25 * min))
    check(s.phase == .standUp, "ครบเวลาแล้วเป็น standUp")
    check(fx.contains(.alert) && fx.contains(.requestAttention), "ครบเวลาแล้วเตือนและเด้ง Dock")
    check(s.progress(at: at(25 * min)) == 1, "progress เต็ม")
}

do { // ครบเวลาตอนจอล็อก → เปลี่ยนสถานะแต่ไม่ส่งเสียง
    var s = session(25)
    let fx = s.handle(.tick(away: true), at: at(25 * min))
    check(s.phase == .standUp && !fx.contains(.alert), "ครบเวลาตอนไม่อยู่ ไม่เตือน")
}

do { // เตือนซ้ำทุก 5 นาที
    var s = session(25)
    _ = s.handle(.tick(away: false), at: at(25 * min))
    check(!s.handle(.tick(away: false), at: at(29 * min)).contains(.alert), "ยังไม่ครบ 5 นาที ไม่เตือนซ้ำ")
    check(s.handle(.tick(away: false), at: at(30 * min)).contains(.alert), "ครบ 5 นาทีเตือนซ้ำ")
    check(s.nextAlertIn(at: at(31 * min)) == 4 * min, "รอบเตือนถัดไปอีก 4 นาที")
}

do { // รับทราบ → พัก หยุดเตือนซ้ำ
    var s = session(25)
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
    var s = session(25)
    _ = s.handle(.tick(away: false), at: at(25 * min))
    s.toggleCheck(0)
    let fx = s.handle(.backToSeat, at: at(28 * min))
    check(fx == [.breakCounted, .clearNotifications], "backToSeat จากช่วงเตือนนับการลุก")
    check(s.phase == .sitting && s.remaining(at: at(28 * min)) == 25 * min, "เริ่มรอบใหม่เต็มเวลา")
    check(s.checked.isEmpty, "checklist ถูกล้าง")
}

do { // กลับมานั่งระหว่างนั่งอยู่ → เริ่มรอบใหม่ ไม่นับการลุก
    var s = session(25)
    check(s.handle(.backToSeat, at: at(10 * min)) == [.clearNotifications], "backToSeat ตอนนั่งไม่นับการลุก")
    check(s.remaining(at: at(10 * min)) == 25 * min, "เริ่มนับใหม่")
}

do { // หยุดชั่วคราว / ทำต่อ
    var s = session(25)
    _ = s.handle(.togglePause, at: at(5 * min))
    check(s.phase == .paused, "หยุดชั่วคราว")
    check(s.remaining(at: at(60 * min)) == 20 * min, "เวลาไม่เดินตอนหยุด")
    check(s.menuTitle(at: at(60 * min)) == "🪑 20:00 ⏸", "menu bar ตอนหยุด")
    _ = s.handle(.togglePause, at: at(60 * min))
    check(s.phase == .sitting && s.remaining(at: at(61 * min)) == 19 * min, "ทำต่อจากเวลาที่เหลือ")
    check(s.handle(.tick(away: false), at: at(80 * min)).contains(.alert), "ทำต่อแล้วเตือนเมื่อครบ")
}

do { // หยุดชั่วคราวไม่มีผลตอนเตือน
    var s = session(25)
    _ = s.handle(.tick(away: false), at: at(25 * min))
    _ = s.handle(.togglePause, at: at(26 * min))
    check(s.phase == .standUp, "togglePause ตอนเตือนไม่มีผล")
}

do { // รีเซ็ต = เวลาเต็ม หยุดรอ
    var s = session(30)
    _ = s.handle(.tick(away: false), at: at(30 * min))
    check(s.handle(.reset, at: at(31 * min)) == [.clearNotifications], "reset ล้างการเตือน")
    check(s.phase == .paused && s.remaining(at: at(31 * min)) == 30 * min, "reset แล้วเวลาเต็ม หยุดรอ")
}

do { // เปลี่ยนความยาวรอบ
    var s = session(40)
    _ = s.handle(.setRules(SitRules(sitMinutes: 25, repeatMinutes: 5, awayMinutes: 5)), at: at(10 * min))
    check(s.durationMinutes == 25 && s.remaining(at: at(10 * min)) == 25 * min, "เปลี่ยนตอนนั่ง = เริ่มรอบใหม่")
    _ = s.handle(.togglePause, at: at(11 * min))
    _ = s.handle(.setRules(SitRules(sitMinutes: 55, repeatMinutes: 5, awayMinutes: 5)), at: at(12 * min))
    check(s.phase == .paused && s.remaining(at: at(12 * min)) == 55 * min, "เปลี่ยนตอนหยุด = เวลาเต็มแบบใหม่ (ค่านอกปุ่มลัดได้)")
    _ = s.handle(.togglePause, at: at(13 * min))
    _ = s.handle(.setRules(SitRules(sitMinutes: 55, repeatMinutes: 10, awayMinutes: 5)), at: at(20 * min))
    check(s.remaining(at: at(20 * min)) == 48 * min, "เปลี่ยนแค่รอบเตือนซ้ำ ไม่เริ่มรอบใหม่")
}

do { // ค่าที่เกินช่วงถูกบีบ
    let r = SitRules(sitMinutes: 1, repeatMinutes: 99, awayMinutes: 0)
    check(r.sitMinutes == 5 && r.repeatMinutes == 30 && r.awayMinutes == 1, "บีบค่าเข้าช่วงตอนสร้าง")
    var r2 = SitRules.standard
    r2.sitMinutes = 500
    check(r2.sitMinutes == 120, "บีบค่าเข้าช่วงตอนแก้")
}

do { // ปิดการเตือนซ้ำ
    var s = session(25, repeat: 0)
    check(s.handle(.tick(away: false), at: at(25 * min)).contains(.alert), "ครบเวลายังเตือนครั้งแรก")
    check(!s.handle(.tick(away: false), at: at(90 * min)).contains(.alert), "ปิดเตือนซ้ำแล้วไม่เตือนอีก")
    _ = s.handle(.setRules(SitRules(sitMinutes: 25, repeatMinutes: 2, awayMinutes: 5)), at: at(91 * min))
    check(s.handle(.tick(away: false), at: at(93 * min)).contains(.alert), "เปิดเตือนซ้ำระหว่างเตือนอยู่ นับจากตอนนั้น")
}

do { // ลุกเองก่อนครบเวลา
    var s = session(40)
    _ = s.handle(.tick(away: false), at: at(1))
    check(s.handle(.standUpNow, at: at(12 * min)) == [.clearNotifications], "ลุกเองได้ระหว่างนั่ง")
    check(s.phase == .onBreak && s.breakElapsed(at: at(13 * min)) == 1 * min, "เข้าช่วงพัก นับเวลาพักจากตอนกด")
    check(!s.handle(.tick(away: false), at: at(60 * min)).contains(.alert), "ช่วงพักที่ลุกเองไม่เตือน")
    check(s.handle(.backToSeat, at: at(61 * min)) == [.breakCounted, .clearNotifications], "กลับมานั่งนับเป็นการลุก")
    check(s.phase == .sitting && s.remaining(at: at(61 * min)) == 40 * min, "เริ่มรอบใหม่เต็มเวลา")

    var p = session(40)
    _ = p.handle(.togglePause, at: at(5 * min))
    _ = p.handle(.standUpNow, at: at(6 * min))
    check(p.phase == .onBreak, "ลุกเองได้ตอนหยุดชั่วคราว")
    check(p.handle(.standUpNow, at: at(7 * min)).isEmpty, "กดซ้ำตอนพักอยู่ไม่มีผล")
}

do { // เกณฑ์หายไปปรับได้
    var s = session(40, away: 10)
    check(s.handle(.returned(after: 6 * min), at: at(10 * min)).isEmpty, "ตั้งไว้ 10 นาที หายไป 6 ไม่นับ")
    check(s.handle(.returned(after: 10 * min), at: at(30 * min)).contains(.breakCounted), "หายไปครบ 10 นาทีนับ")
}

do { // ข้อความแจ้งเตือนจากเช็กลิสต์
    check(SitConfig.alertMessage(checklist: ["ยืดตัว", " ", "ดื่มน้ำ"]) == "ถึงเวลาลุกแล้ว! ยืดตัว · ดื่มน้ำ", "ข้อความรวมรายการ ข้ามช่องว่าง")
    check(SitConfig.alertMessage(checklist: []).hasPrefix("ถึงเวลาลุกแล้ว!"), "ไม่มีรายการก็ยังมีข้อความ")
}

do { // หายไปนาน → นับว่าลุกแล้ว
    var s = session(25)
    check(s.handle(.returned(after: 4 * min), at: at(10 * min)).isEmpty, "หายไป 4 นาที ไม่นับ")
    check(s.remaining(at: at(10 * min)) == 15 * min, "หายไปสั้นๆ เวลาเดินต่อ")
    let fx = s.handle(.returned(after: 5 * min), at: at(20 * min))
    check(fx == [.breakCounted, .clearNotifications], "หายไป 5 นาที นับการลุก")
    check(s.remaining(at: at(20 * min)) == 25 * min, "หายไปนาน เริ่มรอบใหม่")
}

do { // หายไปนานตอนหยุดชั่วคราว → ยังหยุดอยู่ แต่เวลาเต็ม
    var s = session(25)
    _ = s.handle(.togglePause, at: at(10 * min))
    check(s.handle(.returned(after: 30 * min), at: at(50 * min)) == [.breakCounted], "หยุดอยู่แล้วหายไป นับการลุก")
    check(s.phase == .paused && s.remaining(at: at(50 * min)) == 25 * min, "ยังหยุดอยู่ เวลาเต็ม")
}

do { // นับเวลานั่งเฉพาะตอนอยู่หน้าจอ
    var s = session(25)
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


// MARK: RoomState / Rewards

do {
    var r = RoomState()
    check(r.coins == RoomState.startingCoins, "เริ่มต้นมีเหรียญ")
    check(r.viewID == "view.city" && r.equipped(.wall)?.id == "wall.white" && r.equipped(.floor)?.id == "floor.oak", "ห้องเปล่าเริ่มต้น")
    check(r.equipped(.bigLeft) == nil, "ยังไม่มีเฟอร์นิเจอร์")
    check(r.buy("right.aquarium") == .notEnoughCoins && r.coins == 50, "เหรียญไม่พอซื้อไม่ได้")
    check(r.buy("left.sofa") == .notEnoughCoins, "โซฟา 80 ซื้อไม่ได้ตอนมี 50")
    check(r.buy("sill.pot") == .bought && r.coins == 35 && r.equipped(.sill)?.id == "sill.pot", "ซื้อแล้ววางให้เลย")
    check(r.buy("sill.pot") == .alreadyOwned && r.coins == 35, "ซื้อซ้ำไม่เสียเหรียญ")
    check(r.buy("nope") == .unknownItem, "ของที่ไม่มีในร้าน")
    check(!r.equip("left.sofa"), "วางของที่ยังไม่มีไม่ได้")
    r.earn(115)
    check(r.coins == 150 && r.totalEarned == 115, "ได้เหรียญ")
    check(r.owns("view.beach") && r.equip("view.beach") && r.viewID == "view.beach" && r.coins == 150, "วิวทุกประเทศใช้ได้ฟรี")
    check(r.equip("view.city") && r.viewID == "view.city", "กลับไปวิวเดิมได้ฟรี")
    r.clear(.sill)
    check(r.equipped(.sill) == nil, "เก็บของออกได้")
    r.clear(.wall)
    check(r.equipped(.wall) != nil, "ผนังเก็บออกไม่ได้")
    let data = try! JSONEncoder().encode(r)
    check(try! JSONDecoder().decode(RoomState.self, from: data) == r, "บันทึกแล้วโหลดกลับได้เหมือนเดิม")
}

do {
    let ids = RoomCatalog.items.map(\.id)
    check(Set(ids).count == ids.count, "รหัสของในร้านไม่ซ้ำ")
    check(RoomCatalog.items.count >= 70, "ของในร้านเยอะพอ (\(RoomCatalog.items.count) ชิ้น)")
    check(RoomCatalog.items(in: .view).count >= 10, "มีวิวอย่างน้อย 10 ประเทศ")
    check(RoomSlot.allCases.allSatisfy { !RoomCatalog.items(in: $0).isEmpty }, "ทุกตำแหน่งมีของให้ซื้อ")
}

// MARK: ช่องในห้อง 16 ช่อง

do {
    check(RoomSlot.allCases.count == 16, "ห้องมี 16 ช่อง")
    let required = RoomSlot.allCases.filter { !$0.canBeEmpty }
    check(Set(required) == [.view, .wall, .floor], "ปล่อยว่างไม่ได้แค่ วิว ผนัง พื้น")
    for slot in RoomSlot.allCases where slot.canBeEmpty {
        check(RoomCatalog.items(in: slot).count >= 4, "ช่อง\(slot.title) มีของให้เลือกอย่างน้อย 4 แบบ")
    }
    check(Set(RoomSlot.allCases.map(\.group)).count == 3, "แบ่งช่องเป็น หน้าต่าง/ผนัง/พื้น")
    check(RoomSlot.allCases.filter { $0.priority == 0 } == [.view, .wall, .floor], "ช่องที่ต้องโชว์เสมอคือ วิว ผนัง พื้น")

    var r = RoomState()
    r.earn(10_000)
    for slot in RoomSlot.allCases {
        let item = RoomCatalog.items(in: slot).last!
        check(r.buy(item.id) == .bought || r.equip(item.id), "ซื้อหรือวางของช่อง\(slot.title) ได้")
        check(r.equipped(slot)?.id == item.id, "ซื้อแล้ววางในช่อง\(slot.title)")
    }
    for slot in RoomSlot.allCases { r.clear(slot) }
    check(r.equipped(.view) != nil && r.equipped(.wall) != nil && r.equipped(.floor) != nil, "clear วิว ผนัง พื้นไม่ได้")
    check(RoomSlot.allCases.filter { r.equipped($0) != nil }.count == 3, "ช่องอื่น clear ได้หมด")
    r.buy("left.sofa"); r.clear(.bigLeft)
    check(r.equip("left.sofa") && r.equipped(.bigLeft)?.id == "left.sofa", "ของที่มีแล้ววางกลับได้")
}

do { // เซฟรุ่นเก่า (ช่องเดิม 10 ช่อง) ย้ายของไปช่องใหม่ที่ตรงกัน ไม่หาย
    func old(_ equipped: String) -> RoomState {
        RoomState.load("""
        {"coins":75,"totalEarned":300,
         "owned":["view.city","wall.white","floor.oak","wall.brick","left.sofa","right.plant","decor.art","lamp.bulb","sill.cat","rug.cloud","curtain.navy"],
         "equipped":\(equipped)}
        """.data(using: .utf8))
    }
    let flat = old(#"["view","view.city","wall","wall.brick","floor","floor.oak","leftFurniture","left.sofa","rightFurniture","right.plant","wallDecor","decor.art","lamp","lamp.bulb","sill","sill.cat","rug","rug.cloud","curtain","curtain.navy"]"#)
    let keyed = old(#"{"view":"view.city","wall":"wall.brick","floor":"floor.oak","leftFurniture":"left.sofa","rightFurniture":"right.plant","wallDecor":"decor.art","lamp":"lamp.bulb","sill":"sill.cat","rug":"rug.cloud","curtain":"curtain.navy"}"#)
    for (name, r) in [("แบบ array", flat), ("แบบ object", keyed)] {
        check(r.coins == 75 && r.totalEarned == 300, "\(name): เหรียญไม่หาย (ไม่มีวิวที่ซื้อ ไม่มีเงินคืน)")
        check(r.equipped(.wall)?.id == "wall.brick" && r.equipped(.curtain)?.id == "curtain.navy", "\(name): ผนังและม่านอยู่ที่เดิม")
        check(r.equipped(.bigLeft)?.id == "left.sofa", "\(name): leftFurniture → เฟอร์นิเจอร์ใหญ่ซ้าย")
        check(r.equipped(.cornerRight)?.id == "right.plant", "\(name): ต้นไม้ใหญ่ → มุมขวา")
        check(r.equipped(.wallLeft)?.id == "decor.art", "\(name): wallDecor → ของแขวนผนังซ้าย")
        check(r.equipped(.ceiling)?.id == "lamp.bulb", "\(name): lamp → ไฟเพดาน")
        check(r.equipped(.sill)?.id == "sill.cat" && r.equipped(.rug)?.id == "rug.cloud", "\(name): ขอบหน้าต่างและพรมอยู่ที่เดิม")
        check(r.owns("left.sofa") && r.owns("decor.art"), "\(name): ของที่ซื้อแล้วยังเป็นของเรา")
    }
    let back = RoomState.load(try! JSONEncoder().encode(flat))
    check(back == flat, "บันทึกรุ่นใหม่แล้วโหลดกลับได้เหมือนเดิม")
}

do { // JSON เสีย ว่าง หรืออ้างของที่ไม่มีแล้ว ไม่ทำให้พัง
    check(RoomState.load(nil) == RoomState(), "ไม่มีไฟล์เซฟ = ห้องเริ่มต้น")
    check(RoomState.load(Data()) == RoomState(), "ไฟล์ว่าง = ห้องเริ่มต้น")
    check(RoomState.load("{oops".data(using: .utf8)) == RoomState(), "JSON เสีย = ห้องเริ่มต้น")
    check(RoomState.load("[]".data(using: .utf8)) == RoomState(), "JSON ผิดรูป = ห้องเริ่มต้น")
    let weird = RoomState.load(#"{"coins":-5,"owned":["ghost.item"],"equipped":{"wall":"ghost.item","sill":"sill.cat"}}"#.data(using: .utf8))
    check(weird.coins == 0 && !weird.owns("ghost.item"), "เหรียญติดลบและของผีถูกตัดทิ้ง")
    check(weird.equipped(.wall)?.id == "wall.white" && weird.equipped(.sill) == nil, "ของที่ไม่ได้เป็นเจ้าของไม่ถูกวาง")
}

do {
    check(Rewards.forBreak(checklistDone: false) == 10 && Rewards.forBreak(checklistDone: true) == 15, "เหรียญจากการลุก")
    var w = Rewards()
    check(w.addSitting(9 * 60) == 0, "นั่ง 9 นาทียังไม่ได้เหรียญ")
    check(w.addSitting(2 * 60) == 1, "ครบ 10 นาทีได้ 1 เหรียญ (เก็บเศษ)")
    check(w.addSitting(19 * 60) == 2, "สะสมต่อจากเศษ")
}

// MARK: ประเทศ

do { // catalog ครบ
    let all = CountryCatalog.all
    check(Set(all.map(\.id)).count == all.count && Set(all.map(\.viewID)).count == all.count, "รหัสประเทศและวิวไม่ซ้ำ")
    for c in all {
        check(RoomCatalog.item(c.viewID)?.slot == .view && RoomCatalog.item(c.viewID)?.price == 0, "\(c.name): วิวมีจริงและฟรี")
        check(RoomCatalog.item(c.wallID)?.slot == .wall, "\(c.name): ผนังอยู่ช่องผนัง")
        check(RoomCatalog.item(c.floorID)?.slot == .floor, "\(c.name): พื้นอยู่ช่องพื้น")
        check(RoomCatalog.item(c.curtainID)?.slot == .curtain, "\(c.name): ม่านอยู่ช่องม่าน")
        let sig = RoomCatalog.item(c.signatureID)
        check(sig != nil && sig!.slot.canBeEmpty && sig!.emoji != nil, "\(c.name): มีของประจำชาติ 1 ชิ้น")
        check(c.starterSet.allSatisfy { RoomCatalog.item($0)?.price == 0 }, "\(c.name): ชุดประเทศราคา 0")
        check(!c.name.isEmpty && !c.flag.isEmpty, "\(c.name): มีชื่อไทยและธง")
    }
    check(Set(all.map(\.continent)) == Set(Continent.allCases), "มีประเทศครบทุกทวีป")
    check(all.count == 25, "มีครบ 25 ประเทศ (มี \(all.count))")
    let expect: [Continent: Set<String>] = [
        .asia: ["th", "jp", "id", "kr", "cn", "vn", "sg", "in"],
        .europe: ["gb", "ch", "is", "fr", "it", "es", "de", "nl", "gr"],
        .middleEastAfrica: ["eg", "tr"], .americas: ["us", "br", "ca", "mx"], .oceania: ["nz", "au"],
    ]
    for (c, ids) in expect { check(Set(CountryCatalog.countries(in: c).map(\.id)) == ids, "\(c.title): ประเทศอยู่ทวีปถูก") }
    check(all.allSatisfy { ![.bigLeft, .bigRight, .table].contains(RoomCatalog.item($0.signatureID)!.slot) }, "ของประจำชาติไม่อยู่ช่องเฟอร์นิเจอร์ใหญ่")
    check(Set(CountryCatalog.legacyViews.values).allSatisfy { CountryCatalog.country($0) != nil }, "วิวเดิมแปลงเป็นประเทศที่มีจริง")
    check(CountryCatalog.country("th")?.viewID == "view.bangkok", "ไทย = ริมเจ้าพระยา")
}

do { // chooseCountry: ฟรี ตั้งวิวและชุดตั้งต้น ช่องอื่นไม่ถูกแตะ
    var base = RoomState()
    base.earn(500)
    base.buy("decor.art"); base.buy("left.sofa"); base.buy("rug.cloud"); base.buy("lamp.bulb")
    for c in CountryCatalog.all {
        var r = base
        check(!r.owns(c.wallID), "\(c.name): ยังไม่มีชุดก่อนเลือก")
        check(r.chooseCountry(c.id), "\(c.name): เลือกได้")
        check(r.coins == base.coins, "\(c.name): ไม่เสียเหรียญ")
        check(r.viewID == c.viewID && r.country == c, "\(c.name): วิวเปลี่ยนเป็นประเทศนั้น")
        check(c.starterSet.allSatisfy { r.owns($0) && r.equipped(RoomCatalog.item($0)!.slot)?.id == $0 }, "\(c.name): ใส่ชุดตั้งต้นครบ")
        let sigSlot = RoomCatalog.item(c.signatureID)!.slot
        let untouched = RoomSlot.allCases.filter { ![.view, .wall, .floor, .curtain, sigSlot].contains($0) }
        check(untouched.allSatisfy { r.equipped[$0] == base.equipped[$0] }, "\(c.name): ช่องอื่นไม่ถูกแตะ")
    }
    var r = base
    check(!r.chooseCountry("xx") && r == base, "ประเทศที่ไม่มีไม่เปลี่ยนอะไร")
}

do { // แต่งทับหลังเลือกประเทศ และของในชุดใช้กับประเทศอื่นได้
    var r = RoomState()
    r.chooseCountry("jp")
    check(r.equip("wall.white") && r.equipped(.wall)?.id == "wall.white", "แต่งทับผนังได้")
    r.earn(100); r.buy("curtain.pink")
    check(r.equipped(.wall)?.id == "wall.white" && r.equipped(.curtain)?.id == "curtain.pink", "ค่าที่แต่งเองไม่ถูกเขียนทับ")
    check(r.country?.id == "jp", "ยังเป็นประเทศญี่ปุ่น")
    r.chooseCountry("th")
    check(r.equipped(.wall)?.id == "wall.th", "เลือกประเทศใหม่ได้ชุดใหม่")
    check(r.equip("wall.jp") && r.equipped(.wall)?.id == "wall.jp" && r.country?.id == "th", "เอาผนังญี่ปุ่นมาใช้กับห้องไทยได้")
    let before = r.coins
    check(r.buy("floor.us") == .bought && r.coins == before, "ของชุดประเทศอื่นกดรับได้ฟรี")
    let back = RoomState.load(try! JSONEncoder().encode(r))
    check(back == r && back.country?.id == "th", "บันทึกแล้วโหลดกลับได้ประเทศเดิม")
}

do { // เซฟรุ่นเก่า: คืนเหรียญวิวที่ซื้อ และแปลงวิวเป็นประเทศ
    func v1(owned: [String], view: String) -> RoomState {
        let o = (["view.city", "wall.white", "floor.oak"] + owned).map { "\"\($0)\"" }.joined(separator: ",")
        return RoomState.load(#"{"coins":40,"totalEarned":900,"owned":[\#(o)],"equipped":["view","\#(view)","wall","wall.white","floor","floor.oak"]}"#.data(using: .utf8))
    }
    let beach = v1(owned: ["view.beach", "view.tokyo"], view: "view.beach")
    check(beach.coins == 40 + 150 + 220 && beach.totalEarned == 900, "คืนเหรียญวิวที่เคยซื้อเต็มจำนวน")
    check(beach.country?.id == "id", "beach → อินโดนีเซีย")
    let space = v1(owned: ["view.space", "view.underwater"], view: "view.space")
    check(space.coins == 40 + 400 + 350 && space.country?.id == "th", "อวกาศ → ไทย และคืนเหรียญ")
    check(v1(owned: [], view: "view.underwater").country?.id == "th", "ใต้ทะเล → ไทย")
    check(v1(owned: ["view.aurora"], view: "view.aurora").country?.id == "is", "แสงเหนือ → ไอซ์แลนด์")
    check(v1(owned: [], view: "view.city").country?.id == "us" && v1(owned: [], view: "view.city").coins == 40, "เมือง → สหรัฐฯ ไม่มีเงินคืน")
    let again = RoomState.load(try! JSONEncoder().encode(beach))
    check(again.coins == beach.coins, "โหลดซ้ำไม่คืนเหรียญซ้ำ")
}

// MARK: เฟอร์นิเจอร์วาดเอง

do {
    for slot in [RoomSlot.bigLeft, .bigRight, .table, .shelf, .curtain, .rug] {
        let items = RoomCatalog.items(in: slot)
        let designs = Set(items.compactMap(\.design))
        check((4...6).contains(designs.count), "ช่อง\(slot.title) มีแบบวาดเอง 4–6 แบบ (มี \(designs.count))")
        check(items.allSatisfy { $0.design != nil }, "ของทุกชิ้นในช่อง\(slot.title) เป็นแบบวาดเอง")
        check(items.filter { $0.country == nil }.allSatisfy { (15...150).contains($0.price) }, "ราคาช่อง\(slot.title) อยู่ในช่วง 15–150")
    }
    check(RoomCatalog.items(in: .bigLeft).allSatisfy { $0.emoji == nil } && RoomCatalog.items(in: .bigRight).allSatisfy { $0.emoji == nil },
          "เฟอร์นิเจอร์ใหญ่ไม่ใช่อีโมจิ")
    for slot in [RoomSlot.sill, .windowPlant, .wallLeft, .wallRight, .cornerLeft, .cornerRight] {
        check(RoomCatalog.items(in: slot).allSatisfy { $0.emoji != nil || $0.isFloorLamp }, "ของชิ้นเล็กช่อง\(slot.title) ยังเป็นอีโมจิ")
    }
    // เซฟเก่าที่วางทีวี/ตู้ปลาไว้ช่องใหญ่ ย้ายไปอยู่มุมห้อง ไม่หาย
    let r = RoomState.load(#"{"version":2,"coins":0,"owned":["left.tv","right.aquarium","left.sofa"],"equipped":{"view":"view.city","bigLeft":"left.tv","bigRight":"right.aquarium"}}"#.data(using: .utf8))
    check(r.owns("left.tv") && r.equipped(.cornerLeft)?.id == "left.tv", "ทีวีเดิมย้ายไปมุมซ้าย")
    check(r.equipped(.cornerRight)?.id == "right.aquarium" && r.equipped(.bigRight) == nil, "ตู้ปลาเดิมย้ายไปมุมขวา")
}

// MARK: ของที่กดเปลี่ยนสถานะได้

do {
    var r = RoomState()
    check(r.curtain == .open && r.ceilingLightOn && !r.windowOpen && r.floorLampOn, "ค่าเริ่มต้น: ม่านเปิด ไฟเปิด หน้าต่างปิด โคมเปิด")
    var seen: [CurtainState] = []
    for _ in 0..<4 { r.toggle(.curtain); seen.append(r.curtain) }
    check(seen == [.half, .closed, .open, .half], "ม่านวน เปิด → ปิดครึ่ง → ปิด → เปิด")
    r.toggle(.ceilingLight); r.toggle(.window); r.toggle(.floorLamp)
    check(!r.ceilingLightOn && r.windowOpen && !r.floorLampOn, "ไฟ หน้าต่าง โคมไฟ สลับได้")
    r.toggle(.window)
    check(!r.windowOpen, "กดอีกทีหน้าต่างปิด")
    let back = RoomState.load(try! JSONEncoder().encode(r))
    check(back == r && back.curtain == .half && !back.ceilingLightOn && !back.floorLampOn, "บันทึกแล้วโหลดกลับได้สถานะเดิม")
    let before = r.equipped
    check(r.equipped == before && r.coins == RoomState.startingCoins, "สลับสถานะไม่แตะของและเหรียญ")
    let old = RoomState.load(#"{"version":2,"coins":10,"owned":[],"equipped":{"view":"view.city"}}"#.data(using: .utf8))
    check(old.curtain == .open && old.ceilingLightOn && !old.windowOpen && old.floorLampOn, "เซฟที่ยังไม่มีสถานะได้ค่าเริ่มต้น")
    check(RoomToggle.allCases.allSatisfy { !$0.slots.isEmpty }, "ทุกของที่สลับได้มีช่องของมัน")
    r.earn(200)
    check(!r.hasFloorLamp && r.buy("floorlamp.arc") == .bought && r.hasFloorLamp, "วางโคมไฟตั้งพื้นแล้วรู้ว่ามี")
}

// MARK: Chatter

do {
    var c = Chatter(seed: 42)
    var seen = Set<String>()
    var repeatsNear = false
    var last: [String] = []
    for i in 0..<300 {
        let phase: SitPhase = [.sitting, .sitting, .sitting, .paused, .standUp, .onBreak][i % 6]
        let line = c.line(for: ChatContext(phase: phase, hour: i % 24, viewID: RoomCatalog.items(in: .view)[i % RoomCatalog.items(in: .view).count].id,
                                           sittingMinutes: 17, breaksToday: 3))
        if last.contains(line) { repeatsNear = true }
        last.append(line); if last.count > 20 { last.removeFirst() }
        seen.insert(line)
        if line.contains("{") || line.isEmpty { repeatsNear = true }
    }
    check(!repeatsNear, "ไม่พูดซ้ำ 20 ประโยคล่าสุด และเติมช่องว่างครบ")
    check(seen.count > 180, "300 ครั้ง (ทุกสถานะ) ได้ประโยคไม่ซ้ำเกิน 180 (\(seen.count))")
    var sc = Chatter(seed: 99)
    let sittingLines = Set((0..<300).map { i in sc.line(for: ChatContext(phase: .sitting, hour: i % 24, sittingMinutes: i % 40)) })
    check(sittingLines.count > 250, "ตอนนั่ง 300 ครั้งได้ไม่ซ้ำเกิน 250 (\(sittingLines.count))")
    check(Chatter.approximateVariety > 2000, "ประโยคที่เป็นไปได้เกิน 2000 แบบ (\(Chatter.approximateVariety))")

    var a = Chatter(seed: 7), b = Chatter(seed: 7)
    let ctx = ChatContext(phase: .sitting, hour: 9)
    check(a.line(for: ctx) == b.line(for: ctx), "seed เดียวกันได้ผลเหมือนกัน")
    var d = Chatter(seed: 1)
    let standLines = (0..<30).map { _ in d.line(for: ChatContext(phase: .standUp, hour: 10)) }
    check(standLines.allSatisfy { !$0.contains("นั่งมา") }, "ตอนถึงเวลาลุกไม่พูดเรื่องนั่งต่อ")
}

print(failures == 0 ? "✅ ผ่านทั้งหมด \(count) ข้อ" : "❌ ไม่ผ่าน \(failures)/\(count) ข้อ")
exit(failures == 0 ? 0 : 1)
