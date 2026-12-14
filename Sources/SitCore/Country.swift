// Country — ประเทศของห้อง: วิวนอกหน้าต่าง + ชุดตั้งต้น (ผนัง พื้น ม่าน ของประจำชาติ) + สีการ์ดนาฬิกา
// ทุกประเทศเลือกได้ฟรี เลือกแล้วได้ชุดของประเทศนั้นเก็บไว้ใช้กับห้องอื่นได้

import Foundation

public enum Continent: String, CaseIterable, Sendable {
    case asia, europe, middleEastAfrica, americas, oceania

    public var title: String {
        switch self {
        case .asia: return "เอเชีย"
        case .europe: return "ยุโรป"
        case .middleEastAfrica: return "ตะวันออกกลางและแอฟริกา"
        case .americas: return "อเมริกา"
        case .oceania: return "โอเชียเนีย"
        }
    }
}

public struct Country: Identifiable, Equatable, Sendable {
    public let id: String          // รหัสประเทศ 2 ตัว เช่น "th"
    public let name: String
    public let flag: String
    public let continent: Continent
    public let viewID: String
    /// สีการ์ดนาฬิกาแบบ "ตามประเทศ" (0xRRGGBB)
    public let accent: UInt32
    /// ชุดตั้งต้น: ผนัง พื้น ม่าน และของประจำชาติ
    public let wallID: String, floorID: String, curtainID: String, signatureID: String

    public var starterSet: [String] { [wallID, floorID, curtainID, signatureID] }
}

public enum CountryCatalog {
    public static let all: [Country] = rows.map(\.country)

    public static func country(_ id: String) -> Country? { all.first { $0.id == id } }
    public static func country(forView viewID: String) -> Country? { all.first { $0.viewID == viewID } }
    public static func countries(in continent: Continent) -> [Country] { all.filter { $0.continent == continent } }

    /// ของในชุดประเทศ (ราคา 0 ได้มาเมื่อเลือกประเทศ หรือกดรับฟรีในแผงเลือกแบบ)
    static var items: [RoomItem] { rows.flatMap(\.items) }

    /// วิวเดิม (ก่อนมีประเทศ) → ประเทศ
    public static let legacyViews: [String: String] = [
        "view.city": "us", "view.countryside": "gb", "view.bangkok": "th", "view.beach": "id",
        "view.mountain": "nz", "view.rainforest": "br", "view.snow": "ch", "view.tokyo": "jp",
        "view.desert": "eg", "view.aurora": "is", "view.underwater": "th", "view.space": "th",
    ]
    /// ราคาวิวเดิมที่เคยต้องซื้อ (คืนเหรียญให้ผู้ใช้เดิม)
    public static let legacyViewPrices: [String: Int] = [
        "view.countryside": 100, "view.bangkok": 120, "view.beach": 150, "view.mountain": 150,
        "view.rainforest": 180, "view.snow": 200, "view.tokyo": 220, "view.desert": 220,
        "view.aurora": 300, "view.underwater": 350, "view.space": 400,
    ]
    /// ธีมประเทศเดิมในหน้าตั้งค่า → ประเทศ
    public static let legacyThemes: [String: String] = ["thailand": "th", "japan": "jp", "korea": "kr", "france": "fr"]

    // MARK: ข้อมูล

    private struct Row {
        let id, name, flag: String
        let continent: Continent
        let view: String
        let accent: UInt32
        let wall, floor, curtain: String
        let sig: (slot: RoomSlot, name: String, emoji: String)

        var country: Country {
            Country(id: id, name: name, flag: flag, continent: continent, viewID: view, accent: accent,
                    wallID: "wall.\(id)", floorID: "floor.\(id)", curtainID: "curtain.\(id)", signatureID: "sig.\(id)")
        }
        var items: [RoomItem] {
            [RoomItem("wall.\(id)", wall, .wall, 0, country: id),
             RoomItem("floor.\(id)", floor, .floor, 0, country: id),
             RoomItem("curtain.\(id)", curtain, .curtain, 0, country: id, design: "drape"),
             RoomItem("sig.\(id)", sig.name, sig.slot, 0, sig.emoji, country: id)]
        }
    }

    private static let rows: [Row] = [
        // เอเชีย
        Row(id: "th", name: "ไทย", flag: "🇹🇭", continent: .asia, view: "view.bangkok", accent: 0xF5C542,
            wall: "ผนังไม้สักทอง", floor: "พื้นไม้สัก", curtain: "ม่านผ้าไหมไทย", sig: (.cornerLeft, "ช้างไม้แกะสลัก", "🐘")),
        Row(id: "jp", name: "ญี่ปุ่น", flag: "🇯🇵", continent: .asia, view: "view.tokyo", accent: 0xE11D48,
            wall: "ผนังโชจิ", floor: "เสื่อทาทามิญี่ปุ่น", curtain: "ม่านโนเร็น", sig: (.wallRight, "ธงปลาคาร์ป", "🎏")),
        Row(id: "id", name: "อินโดนีเซีย (บาหลี)", flag: "🇮🇩", continent: .asia, view: "view.beach", accent: 0x14B8A6,
            wall: "ผนังไม้ไผ่", floor: "พื้นหินบาหลี", curtain: "ม่านผ้าบาติก", sig: (.sill, "ดอกลีลาวดี", "🌺")),
        // ยุโรป
        Row(id: "gb", name: "อังกฤษ", flag: "🇬🇧", continent: .europe, view: "view.countryside", accent: 0x3B5BDB,
            wall: "วอลเปเปอร์ลายดอก", floor: "พื้นไม้ก้างปลา", curtain: "ม่านกำมะหยี่แดง", sig: (.sill, "กาน้ำชาอังกฤษ", "🫖")),
        Row(id: "ch", name: "สวิตเซอร์แลนด์", flag: "🇨🇭", continent: .europe, view: "view.snow", accent: 0xDC2626,
            wall: "ผนังไม้ซุงชาเล่ต์", floor: "พื้นไม้สน", curtain: "ม่านลายตารางแดง", sig: (.wallLeft, "กระดิ่งวัวสวิส", "🔔")),
        Row(id: "is", name: "ไอซ์แลนด์", flag: "🇮🇸", continent: .europe, view: "view.aurora", accent: 0x60A5FA,
            wall: "ผนังไม้สีเทาเหนือ", floor: "พื้นไม้ขาว", curtain: "ม่านขนแกะไอซ์แลนด์", sig: (.cornerRight, "ตะกร้าไหมพรมโลปี", "🧶")),
        // ตะวันออกกลางและแอฟริกา
        Row(id: "eg", name: "อียิปต์", flag: "🇪🇬", continent: .middleEastAfrica, view: "view.desert", accent: 0xD4A017,
            wall: "ผนังหินทราย", floor: "พื้นกระเบื้องดินเผา", curtain: "ม่านลินินทอง", sig: (.cornerRight, "รูปปั้นแมวบาสเตต", "🐈‍⬛")),
        // อเมริกา
        Row(id: "us", name: "สหรัฐอเมริกา", flag: "🇺🇸", continent: .americas, view: "view.city", accent: 0x3B82F6,
            wall: "ผนังอิฐนิวยอร์ก", floor: "พื้นไม้โอ๊คอเมริกัน", curtain: "ม่านลายดาว", sig: (.cornerRight, "เทพีเสรีภาพจำลอง", "🗽")),
        Row(id: "br", name: "บราซิล", flag: "🇧🇷", continent: .americas, view: "view.rainforest", accent: 0x16A34A,
            wall: "ผนังเขียวทรอปิคอล", floor: "พื้นไม้ทรอปิคอล", curtain: "ม่านลายใบไม้", sig: (.cornerLeft, "คอนนกมาคอว์", "🦜")),
        // โอเชียเนีย
        Row(id: "nz", name: "นิวซีแลนด์", flag: "🇳🇿", continent: .oceania, view: "view.mountain", accent: 0x0F766E,
            wall: "ผนังไม้ฟาร์ม", floor: "พื้นไม้สนนิวซีแลนด์", curtain: "ม่านขนแกะ", sig: (.cornerLeft, "ตุ๊กตาแกะ", "🐑")),
    ]
}
