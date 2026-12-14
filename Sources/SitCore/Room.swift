// Room — เกมแต่งห้อง: เหรียญที่ได้จากการลุก, ร้านค้า, ของที่มีและที่วางอยู่
// "ห้อง" = วิวนอกหน้าต่าง ซื้อห้องใหม่ = ได้วิวใหม่ ส่วนเฟอร์นิเจอร์ใช้ได้ทุกห้อง

import Foundation

/// ช่องในห้อง วางได้ช่องละ 1 ชิ้น แบ่งเป็น 3 กลุ่ม: หน้าต่าง ผนัง พื้น
public enum RoomSlot: String, CaseIterable, Codable, Sendable {
    // หน้าต่าง
    case view, curtain, sill, windowPlant
    // ผนัง
    case wall, wallLeft, wallRight, shelf, ceiling
    // พื้น
    case floor, rug, bigLeft, bigRight, table, cornerLeft, cornerRight

    public var title: String {
        switch self {
        case .view: return "ประเทศ (วิว)"
        case .curtain: return "ม่าน"
        case .sill: return "ขอบหน้าต่าง"
        case .windowPlant: return "กระถางแขวน"
        case .wall: return "ผนัง"
        case .wallLeft: return "ของแขวนผนังซ้าย"
        case .wallRight: return "ของแขวนผนังขวา"
        case .shelf: return "ชั้นวางติดผนัง"
        case .ceiling: return "ไฟเพดาน"
        case .floor: return "พื้น"
        case .rug: return "พรม"
        case .bigLeft: return "เฟอร์นิเจอร์ใหญ่ซ้าย"
        case .bigRight: return "เฟอร์นิเจอร์ใหญ่ขวา"
        case .table: return "โต๊ะกลาง"
        case .cornerLeft: return "มุมซ้าย"
        case .cornerRight: return "มุมขวา"
        }
    }

    public enum Group: String, Sendable { case window, wall, floor }

    public var group: Group {
        switch self {
        case .view, .curtain, .sill, .windowPlant: return .window
        case .wall, .wallLeft, .wallRight, .shelf, .ceiling: return .wall
        case .floor, .rug, .bigLeft, .bigRight, .table, .cornerLeft, .cornerRight: return .floor
        }
    }

    /// ความสำคัญ 0 (ต้องมีเสมอ) ... 3 (ซ่อนก่อนเมื่อหน้าต่างเล็ก)
    public var priority: Int {
        switch self {
        case .view, .wall, .floor: return 0
        case .curtain, .rug, .bigLeft, .bigRight, .ceiling: return 1
        case .table, .sill, .wallLeft: return 2
        case .windowPlant, .wallRight, .shelf, .cornerLeft, .cornerRight: return 3
        }
    }

    /// ช่องที่ปล่อยว่างได้ (วิว ผนัง พื้น ต้องมีเสมอ)
    public var canBeEmpty: Bool { ![.view, .wall, .floor].contains(self) }
}

/// สถานะม่าน วนตามลำดับ เปิด → ปิดครึ่ง → ปิด → เปิด
public enum CurtainState: String, Codable, CaseIterable, Sendable {
    case open, half, closed

    public var next: CurtainState {
        switch self {
        case .open: return .half
        case .half: return .closed
        case .closed: return .open
        }
    }
}

/// ของในห้องที่คลิกแล้วเปลี่ยนสถานะได้ทันที (ไม่ต้องเข้าโหมดแต่ง)
public enum RoomToggle: String, CaseIterable, Sendable {
    case curtain, ceilingLight, window, floorLamp

    /// ช่องที่ของชิ้นนี้อยู่
    public var slots: [RoomSlot] {
        switch self {
        case .curtain: return [.curtain]
        case .ceilingLight: return [.ceiling]
        case .window: return [.view]
        case .floorLamp: return [.cornerLeft, .cornerRight]
        }
    }
}

public struct RoomItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let slot: RoomSlot
    public let price: Int
    public let emoji: String?     // ของที่วาดด้วย emoji (วิว ผนัง พื้น พรม วาดเอง)
    /// ของในชุดประเทศ (ได้มาตอนเลือกประเทศนั้น)
    public let country: String?
    /// แบบที่วาดเอง (เฟอร์นิเจอร์ใหญ่ โต๊ะ ชั้นวาง ม่าน พรม) ถ้ามี emoji ด้วย = ของชิ้นเล็กที่วางบนนั้น
    public let design: String?

    public init(_ id: String, _ name: String, _ slot: RoomSlot, _ price: Int, _ emoji: String? = nil,
                country: String? = nil, design: String? = nil) {
        self.id = id; self.name = name; self.slot = slot; self.price = price; self.emoji = emoji
        self.country = country; self.design = design
    }

    /// โคมไฟตั้งพื้น (คลิกเปิด/ปิดได้)
    public var isFloorLamp: Bool { id.hasPrefix("floorlamp.") }
}

public enum RoomCatalog {
    public static let items: [RoomItem] = views + walls + floors + curtains + sills + windowPlants
        + wallLeft + wallRight + shelves + ceiling + rugs + bigLeft + bigRight + tables + cornerLeft + cornerRight
        + CountryCatalog.items

    public static func item(_ id: String) -> RoomItem? { byID[id] }
    public static func items(in slot: RoomSlot) -> [RoomItem] { items.filter { $0.slot == slot } }

    private static let byID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })

    /// วิวนอกหน้าต่าง = ประเทศ เลือกได้ฟรีทุกประเทศ
    static let views: [RoomItem] = CountryCatalog.all.map { RoomItem($0.viewID, "\($0.flag) \($0.name)", .view, 0) }
    static let walls: [RoomItem] = [
        .init("wall.white", "ผนังขาว", .wall, 0),
        .init("wall.cream", "ครีมอุ่น", .wall, 20),
        .init("wall.sage", "เขียวเซจ", .wall, 30),
        .init("wall.blush", "ชมพูพีช", .wall, 30),
        .init("wall.sky", "ฟ้าพาสเทล", .wall, 30),
        .init("wall.navy", "กรมท่า", .wall, 40),
        .init("wall.stripes", "ลายทาง", .wall, 50),
        .init("wall.wood", "ไม้ระแนง", .wall, 60),
        .init("wall.brick", "อิฐเปลือย", .wall, 60),
        .init("wall.stars", "ลายดาว", .wall, 80),
    ]
    static let floors: [RoomItem] = [
        .init("floor.oak", "ไม้โอ๊ค", .floor, 0),
        .init("floor.walnut", "ไม้วอลนัท", .floor, 30),
        .init("floor.tiles", "กระเบื้องลาย", .floor, 40),
        .init("floor.carpet", "พรมเต็มห้อง", .floor, 40),
        .init("floor.tatami", "เสื่อทาทามิ", .floor, 50),
        .init("floor.marble", "หินอ่อน", .floor, 80),
    ]
    static let curtains: [RoomItem] = [
        .init("curtain.sheer", "ม่านโปร่งขาว", .curtain, 20, design: "sheer"),
        .init("curtain.beige", "ม่านเบจ", .curtain, 30, design: "drape"),
        .init("curtain.pink", "ม่านชมพู", .curtain, 30, design: "drape"),
        .init("curtain.navy", "ม่านกรม", .curtain, 40, design: "drape"),
        .init("curtain.cafe", "ม่านคาเฟ่ครึ่งบาน", .curtain, 35, design: "cafe"),
        .init("curtain.blind", "มู่ลี่ม้วน", .curtain, 45, design: "blind"),
        .init("curtain.vines", "ม่านเถาไม้", .curtain, 60, design: "vines"),
    ]
    static let sills: [RoomItem] = [
        .init("sill.coffee", "แก้วกาแฟ", .sill, 10, "☕️"),
        .init("sill.book", "หนังสืออ่านเล่น", .sill, 10, "📖"),
        .init("sill.pot", "กระถางเล็ก", .sill, 15, "🪴"),
        .init("sill.cactus", "กระบองเพชร", .sill, 15, "🌵"),
        .init("sill.candle", "เทียนหอม", .sill, 20, "🕯️"),
        .init("sill.bear", "หมีน้อย", .sill, 25, "🧸"),
        .init("sill.chime", "กระดิ่งลม", .sill, 40, "🎐"),
        .init("sill.orb", "ลูกแก้ว", .sill, 50, "🔮"),
        .init("sill.cat", "แมวนอนอาบแดด", .sill, 120, "🐈"),
    ]
    static let windowPlants: [RoomItem] = [
        .init("hang.herb", "สมุนไพรแขวน", .windowPlant, 15, "🌱"),
        .init("hang.fern", "เฟิร์นแขวน", .windowPlant, 20, "🌿"),
        .init("hang.flower", "กระถางดอกไม้", .windowPlant, 30, "🌸"),
        .init("hang.purple", "ดอกไม้สีม่วง", .windowPlant, 40, "🪻"),
        .init("hang.bird", "กรงนกน้อย", .windowPlant, 60, "🐦"),
    ]
    static let wallLeft: [RoomItem] = [
        .init("decor.calendar", "ปฏิทิน", .wallLeft, 10, "📅"),
        .init("decor.art", "ภาพวาด", .wallLeft, 30, "🖼️"),
        .init("decor.poster", "โปสเตอร์ศิลปะ", .wallLeft, 30, "🎨"),
        .init("decor.map", "แผนที่โลก", .wallLeft, 35, "🗺️"),
        .init("decor.clock", "นาฬิกาแขวน", .wallLeft, 40, "🕰️"),
        .init("decor.mirror", "กระจก", .wallLeft, 40, "🪞"),
        .init("decor.moon", "ไฟรูปจันทร์", .wallLeft, 50, "🌙"),
    ]
    static let wallRight: [RoomItem] = [
        .init("wallr.pennant", "ธงสามเหลี่ยม", .wallRight, 15, "🚩"),
        .init("wallr.photo", "รูปถ่ายติดผนัง", .wallRight, 20, "📷"),
        .init("wallr.hat", "หมวกแขวน", .wallRight, 25, "👒"),
        .init("wallr.medal", "เหรียญรางวัล", .wallRight, 30, "🏅"),
        .init("wallr.feather", "ตาข่ายดักฝัน", .wallRight, 35, "🪶"),
        .init("wallr.mask", "หน้ากากละคร", .wallRight, 40, "🎭"),
    ]
    static let shelves: [RoomItem] = [
        .init("shelf.books", "ชั้นไม้กับหนังสือ", .shelf, 30, "📚", design: "plank"),
        .init("shelf.plants", "ชั้นลอยสีขาวกับต้นไม้", .shelf, 35, "🪴", design: "floating"),
        .init("shelf.trophy", "ชั้นสองชั้นกับถ้วยรางวัล", .shelf, 40, "🏆", design: "double"),
        .init("shelf.radio", "ชั้นช่องกับวิทยุเก่า", .shelf, 45, "📻", design: "cubby"),
    ]
    static let ceiling: [RoomItem] = [
        .init("lamp.bulb", "หลอดไฟวินเทจ", .ceiling, 20, "💡"),
        .init("lamp.oil", "ตะเกียง", .ceiling, 30, "🪔"),
        .init("lamp.lantern", "โคมญี่ปุ่น", .ceiling, 40, "🏮"),
        .init("lamp.star", "ไฟดาว", .ceiling, 45, "🌟"),
        .init("lamp.fairy", "ไฟประดับหน้าต่าง", .ceiling, 50),
    ]
    static let bigLeft: [RoomItem] = [
        .init("left.beanbag", "บีนแบ็ก", .bigLeft, 50, design: "beanbag"),
        .init("left.sofa", "โซฟา", .bigLeft, 80, design: "sofa"),
        .init("left.bed", "เตียงนุ่ม", .bigLeft, 100, design: "bed"),
        .init("left.bookcase", "ตู้หนังสือสูง", .bigLeft, 110, design: "bookcase"),
        .init("left.piano", "เปียโน", .bigLeft, 150, design: "piano"),
    ]
    static let bigRight: [RoomItem] = [
        .init("right.armchair", "อาร์มแชร์", .bigRight, 60, design: "armchair"),
        .init("right.dresser", "ตู้ลิ้นชัก", .bigRight, 70, design: "dresser"),
        .init("right.desk", "โต๊ะคอม", .bigRight, 90, design: "desk"),
        .init("right.tvstand", "ทีวีกับชั้นวาง", .bigRight, 90, design: "tvstand"),
        .init("right.wardrobe", "ตู้เสื้อผ้า", .bigRight, 110, design: "wardrobe"),
    ]
    /// โต๊ะกลาง: แบบโต๊ะวาดเอง + ของชิ้นเล็กบนโต๊ะ
    static let tables: [RoomItem] = [
        .init("table.fruit", "โต๊ะไม้กับตะกร้าผลไม้", .table, 15, "🍎", design: "wood"),
        .init("table.tea", "โต๊ะกลมกับชุดน้ำชา", .table, 20, "🍵", design: "round"),
        .init("table.vase", "โต๊ะกระจกกับแจกัน", .table, 30, "💐", design: "glass"),
        .init("table.games", "โคทัตสึกับบอร์ดเกม", .table, 40, "🎲", design: "kotatsu"),
        .init("table.marble", "โต๊ะหินอ่อนกับหนังสือ", .table, 50, "📖", design: "marble"),
    ]
    static let cornerLeft: [RoomItem] = [
        .init("cornerl.umbrella", "ที่เสียบร่ม", .cornerLeft, 15, "☂️"),
        .init("cornerl.ball", "ลูกบอล", .cornerLeft, 15, "⚽"),
        .init("left.chair", "เก้าอี้ไม้", .cornerLeft, 30, "🪑"),
        .init("left.books", "กองหนังสือ", .cornerLeft, 60, "📚"),
        .init("left.bear", "หมีตัวใหญ่", .cornerLeft, 70, "🧸"),
        .init("left.tv", "ทีวีเล็ก", .cornerLeft, 60, "📺"),
        .init("floorlamp.arc", "โคมไฟตั้งพื้นโค้ง", .cornerLeft, 60),
    ]
    static let cornerRight: [RoomItem] = [
        .init("right.basket", "ตะกร้าผ้า", .cornerRight, 15, "🧺"),
        .init("cornerr.sunflower", "ทานตะวัน", .cornerRight, 25, "🌻"),
        .init("cornerr.cactus", "กระบองเพชรใหญ่", .cornerRight, 30, "🌵"),
        .init("right.plant", "ต้นไม้ใหญ่", .cornerRight, 40, "🪴"),
        .init("right.coffee", "มุมกาแฟ", .cornerRight, 80, "☕️"),
        .init("right.guitar", "กีตาร์", .cornerRight, 70, "🎸"),
        .init("right.tree", "ต้นคริสต์มาส", .cornerRight, 100, "🎄"),
        .init("right.aquarium", "ตู้ปลา", .cornerRight, 120, "🐠"),
        .init("floorlamp.paper", "โคมกระดาษตั้งพื้น", .cornerRight, 55),
    ]
    static let rugs: [RoomItem] = [
        .init("rug.beige", "พรมกลมเบจ", .rug, 20, design: "oval"),
        .init("rug.pink", "พรมกลมชมพู", .rug, 25, design: "oval"),
        .init("rug.stripes", "พรมลายทาง", .rug, 30, design: "stripes"),
        .init("rug.checker", "พรมตาราง", .rug, 40, design: "checker"),
        .init("rug.cloud", "พรมก้อนเมฆ", .rug, 50, design: "cloud"),
        .init("rug.persian", "พรมเปอร์เซีย", .rug, 70, design: "persian"),
    ]
}

/// เหรียญ ของที่มี และของที่วางอยู่ในห้อง (บันทึกเป็น JSON)
public struct RoomState: Codable, Equatable, Sendable {
    public enum BuyResult: Equatable, Sendable { case bought, alreadyOwned, notEnoughCoins, unknownItem }

    public static let startingCoins = 50
    /// รุ่นของไฟล์เซฟ (1 = ก่อนมีช่องใหม่/ประเทศ ไม่มี field นี้)
    public static let currentVersion = 2

    public private(set) var coins: Int
    public private(set) var totalEarned: Int
    public private(set) var owned: Set<String>
    public private(set) var equipped: [RoomSlot: String]

    // ของที่คลิกเปลี่ยนสถานะได้ (บันทึกพร้อมห้อง)
    public private(set) var curtain: CurtainState = .open
    public private(set) var ceilingLightOn = true
    public private(set) var windowOpen = false
    public private(set) var floorLampOn = true

    public init() {
        coins = Self.startingCoins
        totalEarned = 0
        owned = Self.starterOwned
        equipped = Self.starterEquipped
    }

    /// ของราคา 0 (ที่ไม่ใช่ชุดประเทศ) มีให้ตั้งแต่แรก = ห้องเปล่า ผนังขาว พื้นไม้ และวิวทุกประเทศ
    private static var starterOwned: Set<String> {
        Set(RoomCatalog.items.filter { $0.price == 0 && $0.country == nil }.map(\.id))
    }
    private static var starterEquipped: [RoomSlot: String] {
        [.view: "view.city", .wall: "wall.white", .floor: "floor.oak"]
    }

    public func owns(_ id: String) -> Bool { owned.contains(id) }
    public func equipped(_ slot: RoomSlot) -> RoomItem? { equipped[slot].flatMap(RoomCatalog.item) }
    public var viewID: String { equipped[.view] ?? "view.city" }
    /// ประเทศปัจจุบัน (ตามวิวนอกหน้าต่าง)
    public var country: Country? { CountryCatalog.country(forView: viewID) }

    /// เลือกประเทศ (ฟรี): ตั้งวิว แล้วใส่ชุดตั้งต้นทับ ผนัง พื้น ม่าน และของประจำชาติ
    /// ของในชุดเข้าไปอยู่ในของที่มีแล้ว (ใช้กับประเทศอื่นได้) ช่องอื่นที่แต่งไว้ไม่ถูกแตะ
    @discardableResult
    public mutating func chooseCountry(_ id: String) -> Bool {
        guard let c = CountryCatalog.country(id) else { return false }
        equipped[.view] = c.viewID
        for itemID in c.starterSet {
            guard let item = RoomCatalog.item(itemID) else { continue }
            owned.insert(itemID)
            equipped[item.slot] = itemID
        }
        return true
    }

    public mutating func earn(_ amount: Int) {
        guard amount > 0 else { return }
        coins += amount
        totalEarned += amount
    }

    /// ซื้อแล้ววางให้เลย
    @discardableResult
    public mutating func buy(_ id: String) -> BuyResult {
        guard let item = RoomCatalog.item(id) else { return .unknownItem }
        guard !owns(id) else { return .alreadyOwned }
        guard coins >= item.price else { return .notEnoughCoins }
        coins -= item.price
        owned.insert(id)
        equipped[item.slot] = id
        return .bought
    }

    /// วางของที่มีอยู่แล้ว
    @discardableResult
    public mutating func equip(_ id: String) -> Bool {
        guard owns(id), let item = RoomCatalog.item(id) else { return false }
        equipped[item.slot] = id
        return true
    }

    /// เก็บของออกจากช่อง (วิว ผนัง พื้น เก็บไม่ได้)
    public mutating func clear(_ slot: RoomSlot) {
        guard slot.canBeEmpty else { return }
        equipped[slot] = nil
    }

    /// มีโคมไฟตั้งพื้นวางอยู่ไหม
    public var hasFloorLamp: Bool { [RoomSlot.cornerLeft, .cornerRight].contains { equipped($0)?.isFloorLamp == true } }

    /// คลิกของในห้อง: ม่านวน เปิด → ปิดครึ่ง → ปิด, ไฟ/หน้าต่าง/โคมไฟ สลับเปิดปิด
    public mutating func toggle(_ t: RoomToggle) {
        switch t {
        case .curtain: curtain = curtain.next
        case .ceilingLight: ceilingLightOn.toggle()
        case .window: windowOpen.toggle()
        case .floorLamp: floorLampOn.toggle()
        }
    }

    // MARK: บันทึก / โหลด

    /// โหลดจาก JSON ที่บันทึกไว้ ถ้าไม่มี เสีย หรืออ่านไม่ออก ได้ห้องเริ่มต้นแทน (แอปไม่พัง)
    public static func load(_ data: Data?) -> RoomState {
        guard let data, !data.isEmpty, let r = try? JSONDecoder().decode(RoomState.self, from: data) else { return RoomState() }
        return r
    }

    private enum CodingKeys: String, CodingKey {
        case version, coins, totalEarned, owned, equipped, curtain, ceilingLightOn, windowOpen, floorLampOn
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        coins = max(0, (try? c.decodeIfPresent(Int.self, forKey: .coins)) ?? Self.startingCoins)
        totalEarned = max(0, (try? c.decodeIfPresent(Int.self, forKey: .totalEarned)) ?? 0)
        let version = (try? c.decodeIfPresent(Int.self, forKey: .version)) ?? 1
        let ownedIDs = (try? c.decodeIfPresent([String].self, forKey: .owned)) ?? []
        owned = Self.starterOwned.union(ownedIDs.filter { RoomCatalog.item($0) != nil })
        // รุ่น 1: วิวเคยต้องซื้อ ตอนนี้ฟรีหมด คืนเหรียญเต็มจำนวน
        if version < 2 {
            coins += Set(ownedIDs).reduce(0) { $0 + (CountryCatalog.legacyViewPrices[$1] ?? 0) }
        }

        // รุ่น 2 เก็บเป็น {"ช่อง": "ของ"} ส่วนรุ่น 1 (Dictionary ที่ key เป็น enum) เก็บเป็น ["ช่อง", "ของ", ...]
        var pairs: [(String, String)] = []
        if let dict = try? c.decodeIfPresent([String: String].self, forKey: .equipped) {
            pairs = dict.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
        } else if let flat = try? c.decodeIfPresent([String].self, forKey: .equipped) {
            pairs = stride(from: 0, to: flat.count - 1, by: 2).map { (flat[$0], flat[$0 + 1]) }
        }
        // วางของตามช่องใน catalog ปัจจุบัน: ของจากช่องเดิมที่ถูกแยก/เปลี่ยนชื่อ จะย้ายไปช่องใหม่ที่ตรงกันเอง
        var eq = Self.starterEquipped
        for (_, raw) in pairs {
            // วิวเดิมที่ตัดทิ้ง (ใต้น้ำ อวกาศ) กลายเป็นไทย
            let id = raw.hasPrefix("view.") && RoomCatalog.item(raw) == nil
                ? CountryCatalog.legacyViews[raw].flatMap { CountryCatalog.country($0) }?.viewID ?? raw : raw
            guard let item = RoomCatalog.item(id), owned.contains(id) else { continue }
            eq[item.slot] = id
        }
        equipped = eq
        curtain = (try? c.decodeIfPresent(CurtainState.self, forKey: .curtain)) ?? .open
        ceilingLightOn = (try? c.decodeIfPresent(Bool.self, forKey: .ceilingLightOn)) ?? true
        windowOpen = (try? c.decodeIfPresent(Bool.self, forKey: .windowOpen)) ?? false
        floorLampOn = (try? c.decodeIfPresent(Bool.self, forKey: .floorLampOn)) ?? true
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(Self.currentVersion, forKey: .version)
        try c.encode(coins, forKey: .coins)
        try c.encode(totalEarned, forKey: .totalEarned)
        try c.encode(owned.sorted(), forKey: .owned)
        try c.encode(Dictionary(uniqueKeysWithValues: equipped.map { ($0.key.rawValue, $0.value) }), forKey: .equipped)
        try c.encode(curtain, forKey: .curtain)
        try c.encode(ceilingLightOn, forKey: .ceilingLightOn)
        try c.encode(windowOpen, forKey: .windowOpen)
        try c.encode(floorLampOn, forKey: .floorLampOn)
    }
}

/// กติกาการให้เหรียญ
public struct Rewards: Equatable, Sendable {
    public static let perBreak = 10          // ลุกหนึ่งครั้ง
    public static let checklistBonus = 5     // ติ๊กเช็กลิสต์ครบ
    public static let sittingSecondsPerCoin: TimeInterval = 10 * 60   // นั่ง 10 นาที = 1 เหรียญ

    private var sittingCarry: TimeInterval = 0
    public init() {}

    public static func forBreak(checklistDone: Bool) -> Int { perBreak + (checklistDone ? checklistBonus : 0) }

    /// สะสมเวลานั่ง คืนจำนวนเหรียญที่ได้ (เศษเก็บไว้รอบหน้า)
    public mutating func addSitting(_ seconds: TimeInterval) -> Int {
        sittingCarry += max(0, seconds)
        let coins = Int(sittingCarry / Self.sittingSecondsPerCoin)
        sittingCarry -= TimeInterval(coins) * Self.sittingSecondsPerCoin
        return coins
    }
}
