// Room — เกมแต่งห้อง: เหรียญที่ได้จากการลุก, ร้านค้า, ของที่มีและที่วางอยู่
// "ห้อง" = วิวนอกหน้าต่าง ซื้อห้องใหม่ = ได้วิวใหม่ ส่วนเฟอร์นิเจอร์ใช้ได้ทุกห้อง

import Foundation

/// ตำแหน่งในห้อง วางได้ตำแหน่งละ 1 ชิ้น
public enum RoomSlot: String, CaseIterable, Codable, Sendable {
    case view, wall, floor, curtain, leftFurniture, rightFurniture, sill, wallDecor, rug, lamp

    public var title: String {
        switch self {
        case .view: return "ห้อง / วิว"
        case .wall: return "ผนัง"
        case .floor: return "พื้น"
        case .curtain: return "ผ้าม่าน"
        case .leftFurniture: return "เฟอร์นิเจอร์ซ้าย"
        case .rightFurniture: return "เฟอร์นิเจอร์ขวา"
        case .sill: return "ขอบหน้าต่าง"
        case .wallDecor: return "ของแต่งผนัง"
        case .rug: return "พรม"
        case .lamp: return "ไฟ"
        }
    }

    /// ตำแหน่งที่ปล่อยว่างได้ (ห้อง ผนัง พื้น ต้องมีเสมอ)
    public var canBeEmpty: Bool { ![.view, .wall, .floor].contains(self) }
}

public struct RoomItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let slot: RoomSlot
    public let price: Int
    public let emoji: String?     // ของที่วาดด้วย emoji (วิว ผนัง พื้น พรม วาดเอง)

    public init(_ id: String, _ name: String, _ slot: RoomSlot, _ price: Int, _ emoji: String? = nil) {
        self.id = id; self.name = name; self.slot = slot; self.price = price; self.emoji = emoji
    }
}

public enum RoomCatalog {
    public static let items: [RoomItem] = views + walls + floors + curtains + left + right + sills + wallDecor + rugs + lamps

    public static func item(_ id: String) -> RoomItem? { byID[id] }
    public static func items(in slot: RoomSlot) -> [RoomItem] { items.filter { $0.slot == slot } }

    private static let byID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })

    static let views: [RoomItem] = [
        .init("view.city", "คอนโดกลางเมือง", .view, 0),
        .init("view.countryside", "บ้านทุ่งนา", .view, 100),
        .init("view.bangkok", "ริมเจ้าพระยา", .view, 120),
        .init("view.beach", "บ้านริมทะเล", .view, 150),
        .init("view.mountain", "กระท่อมบนดอย", .view, 150),
        .init("view.rainforest", "บ้านในป่าฝน", .view, 180),
        .init("view.snow", "กระท่อมหิมะ", .view, 200),
        .init("view.tokyo", "สตูดิโอโตเกียว", .view, 220),
        .init("view.desert", "โอเอซิสกลางทะเลทราย", .view, 220),
        .init("view.aurora", "บ้านแสงเหนือ", .view, 300),
        .init("view.underwater", "ห้องใต้ทะเล", .view, 350),
        .init("view.space", "สถานีอวกาศ", .view, 400),
    ]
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
        .init("curtain.sheer", "ม่านโปร่งขาว", .curtain, 20),
        .init("curtain.beige", "ม่านเบจ", .curtain, 30),
        .init("curtain.pink", "ม่านชมพู", .curtain, 30),
        .init("curtain.navy", "ม่านกรม", .curtain, 40),
        .init("curtain.vines", "ม่านเถาไม้", .curtain, 60),
    ]
    static let left: [RoomItem] = [
        .init("left.chair", "เก้าอี้ไม้", .leftFurniture, 30, "🪑"),
        .init("left.books", "ชั้นหนังสือ", .leftFurniture, 60, "📚"),
        .init("left.bear", "หมีตัวใหญ่", .leftFurniture, 70, "🧸"),
        .init("left.sofa", "โซฟา", .leftFurniture, 80, "🛋️"),
        .init("left.tv", "ทีวีดูซีรีส์", .leftFurniture, 90, "📺"),
        .init("left.bed", "เตียงนุ่ม", .leftFurniture, 100, "🛏️"),
        .init("left.piano", "เปียโน", .leftFurniture, 150, "🎹"),
    ]
    static let right: [RoomItem] = [
        .init("right.basket", "ตะกร้าผ้า", .rightFurniture, 15, "🧺"),
        .init("right.plant", "ต้นไม้ใหญ่", .rightFurniture, 40, "🪴"),
        .init("right.guitar", "กีตาร์", .rightFurniture, 70, "🎸"),
        .init("right.coffee", "มุมกาแฟ", .rightFurniture, 80, "☕️"),
        .init("right.desk", "โต๊ะคอม", .rightFurniture, 90, "💻"),
        .init("right.tree", "ต้นคริสต์มาส", .rightFurniture, 100, "🎄"),
        .init("right.aquarium", "ตู้ปลา", .rightFurniture, 120, "🐠"),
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
    static let wallDecor: [RoomItem] = [
        .init("decor.calendar", "ปฏิทิน", .wallDecor, 10, "📅"),
        .init("decor.art", "ภาพวาด", .wallDecor, 30, "🖼️"),
        .init("decor.poster", "โปสเตอร์ศิลปะ", .wallDecor, 30, "🎨"),
        .init("decor.map", "แผนที่โลก", .wallDecor, 35, "🗺️"),
        .init("decor.clock", "นาฬิกาแขวน", .wallDecor, 40, "🕰️"),
        .init("decor.mirror", "กระจก", .wallDecor, 40, "🪞"),
        .init("decor.moon", "ไฟรูปจันทร์", .wallDecor, 50, "🌙"),
    ]
    static let rugs: [RoomItem] = [
        .init("rug.beige", "พรมกลมเบจ", .rug, 20),
        .init("rug.pink", "พรมกลมชมพู", .rug, 25),
        .init("rug.stripes", "พรมลายทาง", .rug, 30),
        .init("rug.cloud", "พรมก้อนเมฆ", .rug, 50),
        .init("rug.persian", "พรมเปอร์เซีย", .rug, 70),
    ]
    static let lamps: [RoomItem] = [
        .init("lamp.bulb", "หลอดไฟวินเทจ", .lamp, 20, "💡"),
        .init("lamp.oil", "ตะเกียง", .lamp, 30, "🪔"),
        .init("lamp.lantern", "โคมญี่ปุ่น", .lamp, 40, "🏮"),
        .init("lamp.star", "ไฟดาว", .lamp, 45, "🌟"),
        .init("lamp.fairy", "ไฟประดับหน้าต่าง", .lamp, 50),
    ]
}

/// เหรียญ ของที่มี และของที่วางอยู่ในห้อง (บันทึกเป็น JSON)
public struct RoomState: Codable, Equatable, Sendable {
    public enum BuyResult: Equatable, Sendable { case bought, alreadyOwned, notEnoughCoins, unknownItem }

    public static let startingCoins = 50

    public private(set) var coins: Int
    public private(set) var totalEarned: Int
    public private(set) var owned: Set<String>
    public private(set) var equipped: [RoomSlot: String]

    public init() {
        coins = Self.startingCoins
        totalEarned = 0
        // ของราคา 0 มีให้ตั้งแต่แรก = ห้องเปล่า ผนังขาว พื้นไม้
        let free = RoomCatalog.items.filter { $0.price == 0 }
        owned = Set(free.map(\.id))
        equipped = Dictionary(free.map { ($0.slot, $0.id) }, uniquingKeysWith: { a, _ in a })
    }

    public func owns(_ id: String) -> Bool { owned.contains(id) }
    public func equipped(_ slot: RoomSlot) -> RoomItem? { equipped[slot].flatMap(RoomCatalog.item) }
    public var viewID: String { equipped[.view] ?? "view.city" }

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

    /// เก็บของออกจากตำแหน่ง (ห้อง ผนัง พื้น เก็บไม่ได้)
    public mutating func clear(_ slot: RoomSlot) {
        guard slot.canBeEmpty else { return }
        equipped[slot] = nil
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
