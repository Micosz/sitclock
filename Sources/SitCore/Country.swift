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
        Row(id: "kr", name: "เกาหลีใต้", flag: "🇰🇷", continent: .asia, view: "view.seoul", accent: 0x3056D3,
            wall: "ผนังกระดาษฮันจี", floor: "พื้นอนดลอุ่น", curtain: "ม่านผ้าป่านเกาหลี", sig: (.wallRight, "พัดเกาหลี", "🪭")),
        Row(id: "cn", name: "จีน", flag: "🇨🇳", continent: .asia, view: "view.greatwall", accent: 0xDE2910,
            wall: "ผนังแดงลายทอง", floor: "พื้นไม้มะฮอกกานีจีน", curtain: "ม่านผ้าไหมทอง", sig: (.cornerRight, "มังกรเซรามิก", "🐉")),
        Row(id: "vn", name: "เวียดนาม", flag: "🇻🇳", continent: .asia, view: "view.halong", accent: 0x0E9F6E,
            wall: "ผนังเหลืองฮอยอัน", floor: "กระเบื้องลายเวียดนาม", curtain: "ม่านแดงโคมฮอยอัน", sig: (.sill, "ดอกบัว", "🪷")),
        Row(id: "sg", name: "สิงคโปร์", flag: "🇸🇬", continent: .asia, view: "view.marinabay", accent: 0xEF3340,
            wall: "ผนังกระเบื้องเปอรานากัน", floor: "พื้นกระเบื้องเปอรานากัน", curtain: "ม่านกล้วยไม้", sig: (.cornerLeft, "สิงโตเฝ้าบ้าน", "🦁")),
        Row(id: "in", name: "อินเดีย", flag: "🇮🇳", continent: .asia, view: "view.tajmahal", accent: 0xFF9933,
            wall: "ผนังส้มฝ้าย", floor: "พื้นหินอ่อนขาว", curtain: "ม่านผ้าส่าหรี", sig: (.sill, "ตะเกียงดิยา", "🪔")),
        // ยุโรป
        Row(id: "gb", name: "อังกฤษ", flag: "🇬🇧", continent: .europe, view: "view.countryside", accent: 0x3B5BDB,
            wall: "วอลเปเปอร์ลายดอก", floor: "พื้นไม้ก้างปลา", curtain: "ม่านกำมะหยี่แดง", sig: (.sill, "กาน้ำชาอังกฤษ", "🫖")),
        Row(id: "ch", name: "สวิตเซอร์แลนด์", flag: "🇨🇭", continent: .europe, view: "view.snow", accent: 0xDC2626,
            wall: "ผนังไม้ซุงชาเล่ต์", floor: "พื้นไม้สน", curtain: "ม่านลายตารางแดง", sig: (.wallLeft, "กระดิ่งวัวสวิส", "🔔")),
        Row(id: "is", name: "ไอซ์แลนด์", flag: "🇮🇸", continent: .europe, view: "view.aurora", accent: 0x60A5FA,
            wall: "ผนังไม้สีเทาเหนือ", floor: "พื้นไม้ขาว", curtain: "ม่านขนแกะไอซ์แลนด์", sig: (.cornerRight, "ตะกร้าไหมพรมโลปี", "🧶")),
        Row(id: "fr", name: "ฝรั่งเศส", flag: "🇫🇷", continent: .europe, view: "view.paris", accent: 0x6366F1,
            wall: "ผนังบัวปารีส", floor: "พื้นปาร์เกต์ก้างปลา", curtain: "ม่านลินินขาว", sig: (.sill, "ครัวซองต์", "🥐")),
        Row(id: "it", name: "อิตาลี", flag: "🇮🇹", continent: .europe, view: "view.venice", accent: 0x009246,
            wall: "ผนังปูนเทอร์ราคอตตา", floor: "กระเบื้องดินเผาอิตาลี", curtain: "ม่านเขียวมะกอก", sig: (.cornerLeft, "สกู๊ตเตอร์จำลอง", "🛵")),
        Row(id: "es", name: "สเปน", flag: "🇪🇸", continent: .europe, view: "view.barcelona", accent: 0xC60B1E,
            wall: "ผนังกระเบื้องอาซูเลโฆ", floor: "พื้นกระเบื้องดินเผา", curtain: "ม่านแดงฟลาเมงโก", sig: (.sill, "กระทะปาเอยา", "🥘")),
        Row(id: "de", name: "เยอรมนี", flag: "🇩🇪", continent: .europe, view: "view.neuschwanstein", accent: 0x2B6CB0,
            wall: "ผนังไม้ครึ่งปูน", floor: "พื้นไม้บาวาเรีย", curtain: "ม่านลายตารางฟ้า", sig: (.sill, "เพรทเซล", "🥨")),
        Row(id: "nl", name: "เนเธอร์แลนด์", flag: "🇳🇱", continent: .europe, view: "view.windmills", accent: 0xFF7F00,
            wall: "ผนังกระเบื้องเดลฟต์", floor: "พื้นไม้ดัตช์", curtain: "ม่านส้มดัตช์", sig: (.sill, "ทิวลิปในกระถาง", "🌷")),
        Row(id: "gr", name: "กรีซ", flag: "🇬🇷", continent: .europe, view: "view.santorini", accent: 0x0D5EAF,
            wall: "ผนังปูนขาวซานโตรินี", floor: "พื้นหินขาว", curtain: "ม่านฟ้าทะเลอีเจียน", sig: (.cornerRight, "โถดินเผากรีก", "🏺")),
        // ตะวันออกกลางและแอฟริกา
        Row(id: "eg", name: "อียิปต์", flag: "🇪🇬", continent: .middleEastAfrica, view: "view.desert", accent: 0xD4A017,
            wall: "ผนังหินทราย", floor: "พื้นกระเบื้องดินเผา", curtain: "ม่านลินินทอง", sig: (.cornerRight, "รูปปั้นแมวบาสเตต", "🐈‍⬛")),
        Row(id: "tr", name: "ตุรกี", flag: "🇹🇷", continent: .middleEastAfrica, view: "view.cappadocia", accent: 0x0EA5E9,
            wall: "ผนังกระเบื้องอิซนิก", floor: "พรมตุรกี", curtain: "ม่านเขียวหัวเป็ด", sig: (.wallLeft, "ตานาซาร์", "🧿")),
        // อเมริกา
        Row(id: "us", name: "สหรัฐอเมริกา", flag: "🇺🇸", continent: .americas, view: "view.city", accent: 0x3B82F6,
            wall: "ผนังอิฐนิวยอร์ก", floor: "พื้นไม้โอ๊คอเมริกัน", curtain: "ม่านลายดาว", sig: (.cornerRight, "เทพีเสรีภาพจำลอง", "🗽")),
        Row(id: "br", name: "บราซิล", flag: "🇧🇷", continent: .americas, view: "view.rainforest", accent: 0x16A34A,
            wall: "ผนังเขียวทรอปิคอล", floor: "พื้นไม้ทรอปิคอล", curtain: "ม่านลายใบไม้", sig: (.cornerLeft, "คอนนกมาคอว์", "🦜")),
        Row(id: "ca", name: "แคนาดา", flag: "🇨🇦", continent: .americas, view: "view.canada", accent: 0xD52B1E,
            wall: "ผนังไม้ซุงแคนาดา", floor: "พื้นไม้เมเปิล", curtain: "ม่านลายตารางแดง", sig: (.wallRight, "ใบเมเปิลแขวน", "🍁")),
        Row(id: "mx", name: "เม็กซิโก", flag: "🇲🇽", continent: .americas, view: "view.maya", accent: 0xEC4899,
            wall: "ผนังชมพูเม็กซิกัน", floor: "กระเบื้องทาลาเวรา", curtain: "ม่านส้มเซราเป", sig: (.wallRight, "ปิญาต้า", "🪅")),
        // โอเชียเนีย
        Row(id: "nz", name: "นิวซีแลนด์", flag: "🇳🇿", continent: .oceania, view: "view.mountain", accent: 0x0F766E,
            wall: "ผนังไม้ฟาร์ม", floor: "พื้นไม้สนนิวซีแลนด์", curtain: "ม่านขนแกะ", sig: (.cornerLeft, "ตุ๊กตาแกะ", "🐑")),
        Row(id: "au", name: "ออสเตรเลีย", flag: "🇦🇺", continent: .oceania, view: "view.sydney", accent: 0x0EA5A5,
            wall: "ผนังครีมชายหาด", floor: "พื้นไม้ยูคาลิปตัส", curtain: "ม่านฟ้าทะเล", sig: (.cornerLeft, "จิงโจ้ตุ๊กตา", "🦘")),
    ]
}
