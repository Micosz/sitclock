// RoomLooks — สีและลวดลายของผนัง พื้น ม่าน พรม (รวมชุดประเทศ)

import SwiftUI
import SitCore

enum WallPattern { case plain, stripes, wood, brick, stars, grid, dots, tiles, wainscot }
enum FloorPattern { case planks, tiles, carpet, tatami, marble, herringbone }

struct WallLook { let base: RGB; let accent: RGB; let pattern: WallPattern }
struct FloorLook { let base: RGB; let accent: RGB; let pattern: FloorPattern }

enum RoomPalette {
    static func wall(_ id: String?) -> WallLook {
        if let id, let look = countryWalls[id] { return look }
        switch id {
        case "wall.cream": return WallLook(base: RGB(0.97, 0.92, 0.82), accent: RGB(0.9, 0.84, 0.72), pattern: .plain)
        case "wall.sage": return WallLook(base: RGB(0.74, 0.82, 0.72), accent: RGB(0.66, 0.75, 0.64), pattern: .plain)
        case "wall.blush": return WallLook(base: RGB(0.97, 0.84, 0.81), accent: RGB(0.92, 0.76, 0.74), pattern: .plain)
        case "wall.sky": return WallLook(base: RGB(0.79, 0.88, 0.96), accent: RGB(0.7, 0.81, 0.92), pattern: .plain)
        case "wall.navy": return WallLook(base: RGB(0.2, 0.26, 0.4), accent: RGB(0.16, 0.21, 0.33), pattern: .plain)
        case "wall.stripes": return WallLook(base: RGB(0.97, 0.93, 0.86), accent: RGB(0.86, 0.78, 0.9), pattern: .stripes)
        case "wall.wood": return WallLook(base: RGB(0.74, 0.57, 0.4), accent: RGB(0.6, 0.45, 0.3), pattern: .wood)
        case "wall.brick": return WallLook(base: RGB(0.72, 0.4, 0.32), accent: RGB(0.86, 0.8, 0.74), pattern: .brick)
        case "wall.stars": return WallLook(base: RGB(0.16, 0.2, 0.36), accent: RGB(1, 0.88, 0.5), pattern: .stars)
        default: return WallLook(base: RGB(0.95, 0.94, 0.92), accent: RGB(0.88, 0.87, 0.85), pattern: .plain)
        }
    }

    static func floor(_ id: String?) -> FloorLook {
        if let id, let look = countryFloors[id] { return look }
        switch id {
        case "floor.walnut": return FloorLook(base: RGB(0.47, 0.32, 0.22), accent: RGB(0.38, 0.25, 0.17), pattern: .planks)
        case "floor.tiles": return FloorLook(base: RGB(0.92, 0.91, 0.88), accent: RGB(0.55, 0.68, 0.74), pattern: .tiles)
        case "floor.carpet": return FloorLook(base: RGB(0.62, 0.57, 0.66), accent: RGB(0.57, 0.52, 0.61), pattern: .carpet)
        case "floor.tatami": return FloorLook(base: RGB(0.8, 0.79, 0.57), accent: RGB(0.3, 0.42, 0.32), pattern: .tatami)
        case "floor.marble": return FloorLook(base: RGB(0.93, 0.93, 0.94), accent: RGB(0.75, 0.75, 0.78), pattern: .marble)
        default: return FloorLook(base: RGB(0.82, 0.66, 0.46), accent: RGB(0.72, 0.56, 0.38), pattern: .planks)
        }
    }

    static func curtain(_ id: String?) -> RGB {
        if let id, let c = countryCurtains[id] { return c }
        switch id {
        case "curtain.sheer": return RGB(1, 1, 1)
        case "curtain.pink": return RGB(0.96, 0.7, 0.76)
        case "curtain.navy": return RGB(0.22, 0.28, 0.45)
        case "curtain.vines": return RGB(0.6, 0.75, 0.55)
        case "curtain.cafe": return RGB(0.95, 0.92, 0.84)
        case "curtain.blind": return RGB(0.93, 0.88, 0.78)
        default: return RGB(0.88, 0.8, 0.68)
        }
    }

    static func rug(_ id: String?) -> (base: RGB, accent: RGB) {
        switch id {
        case "rug.pink": return (RGB(0.96, 0.72, 0.77), RGB(1, 0.85, 0.88))
        case "rug.stripes": return (RGB(0.4, 0.6, 0.75), RGB(0.95, 0.9, 0.8))
        case "rug.cloud": return (RGB(0.98, 0.98, 1), RGB(0.88, 0.9, 0.96))
        case "rug.persian": return (RGB(0.58, 0.16, 0.18), RGB(0.9, 0.72, 0.36))
        case "rug.checker": return (RGB(0.95, 0.93, 0.88), RGB(0.35, 0.5, 0.45))
        default: return (RGB(0.9, 0.82, 0.7), RGB(0.82, 0.73, 0.6))
        }
    }

    // MARK: ชุดประเทศ (ผนัง, พื้น, ม่าน)

    private typealias Look = (wall: WallLook, floor: FloorLook, curtain: RGB)
    private static func w(_ b: RGB, _ a: RGB, _ p: WallPattern) -> WallLook { WallLook(base: b, accent: a, pattern: p) }
    private static func f(_ b: RGB, _ a: RGB, _ p: FloorPattern) -> FloorLook { FloorLook(base: b, accent: a, pattern: p) }

    private static let countryLooks: [String: Look] = [
        "th": (w(RGB(0.8, 0.62, 0.38), RGB(0.66, 0.48, 0.28), .wood), f(RGB(0.62, 0.42, 0.24), RGB(0.5, 0.33, 0.18), .planks), RGB(0.72, 0.2, 0.42)),
        "jp": (w(RGB(0.96, 0.94, 0.88), RGB(0.55, 0.42, 0.3), .grid), f(RGB(0.78, 0.77, 0.55), RGB(0.3, 0.42, 0.32), .tatami), RGB(0.16, 0.25, 0.45)),
        "kr": (w(RGB(0.97, 0.95, 0.9), RGB(0.7, 0.58, 0.45), .grid), f(RGB(0.86, 0.72, 0.45), RGB(0.76, 0.62, 0.37), .planks), RGB(0.82, 0.55, 0.62)),
        "cn": (w(RGB(0.66, 0.14, 0.12), RGB(0.85, 0.65, 0.25), .wainscot), f(RGB(0.3, 0.2, 0.15), RGB(0.22, 0.14, 0.1), .planks), RGB(0.88, 0.7, 0.25)),
        "vn": (w(RGB(0.96, 0.82, 0.42), RGB(0.88, 0.72, 0.32), .wainscot), f(RGB(0.85, 0.82, 0.76), RGB(0.55, 0.32, 0.25), .tiles), RGB(0.86, 0.28, 0.32)),
        "sg": (w(RGB(0.85, 0.92, 0.88), RGB(0.9, 0.55, 0.6), .tiles), f(RGB(0.95, 0.92, 0.86), RGB(0.35, 0.55, 0.6), .tiles), RGB(0.75, 0.45, 0.75)),
        "id": (w(RGB(0.86, 0.76, 0.52), RGB(0.7, 0.58, 0.36), .wood), f(RGB(0.72, 0.68, 0.6), RGB(0.6, 0.56, 0.5), .tiles), RGB(0.55, 0.32, 0.2)),
        "in": (w(RGB(0.98, 0.7, 0.35), RGB(0.9, 0.5, 0.2), .dots), f(RGB(0.95, 0.94, 0.92), RGB(0.8, 0.78, 0.75), .marble), RGB(0.85, 0.2, 0.45)),
        "fr": (w(RGB(0.96, 0.95, 0.92), RGB(0.84, 0.82, 0.78), .wainscot), f(RGB(0.7, 0.52, 0.32), RGB(0.58, 0.42, 0.24), .herringbone), RGB(0.97, 0.96, 0.94)),
        "it": (w(RGB(0.9, 0.62, 0.45), RGB(0.8, 0.52, 0.36), .plain), f(RGB(0.8, 0.5, 0.34), RGB(0.7, 0.42, 0.28), .tiles), RGB(0.2, 0.55, 0.35)),
        "es": (w(RGB(0.95, 0.92, 0.84), RGB(0.2, 0.45, 0.7), .tiles), f(RGB(0.86, 0.6, 0.4), RGB(0.95, 0.9, 0.8), .tiles), RGB(0.75, 0.08, 0.12)),
        "gb": (w(RGB(0.93, 0.9, 0.84), RGB(0.78, 0.5, 0.55), .dots), f(RGB(0.6, 0.44, 0.28), RGB(0.48, 0.34, 0.2), .herringbone), RGB(0.6, 0.1, 0.15)),
        "de": (w(RGB(0.95, 0.92, 0.84), RGB(0.38, 0.24, 0.16), .grid), f(RGB(0.84, 0.68, 0.5), RGB(0.72, 0.56, 0.38), .planks), RGB(0.35, 0.5, 0.75)),
        "nl": (w(RGB(0.97, 0.97, 0.98), RGB(0.2, 0.35, 0.7), .tiles), f(RGB(0.76, 0.6, 0.42), RGB(0.64, 0.48, 0.32), .planks), RGB(0.95, 0.55, 0.35)),
        "ch": (w(RGB(0.7, 0.5, 0.3), RGB(0.55, 0.38, 0.22), .wood), f(RGB(0.86, 0.72, 0.5), RGB(0.74, 0.6, 0.4), .planks), RGB(0.82, 0.18, 0.18)),
        "gr": (w(RGB(0.98, 0.98, 0.97), RGB(0.9, 0.9, 0.88), .plain), f(RGB(0.92, 0.9, 0.86), RGB(0.82, 0.8, 0.76), .tiles), RGB(0.1, 0.37, 0.69)),
        "is": (w(RGB(0.72, 0.74, 0.76), RGB(0.62, 0.64, 0.66), .wood), f(RGB(0.92, 0.9, 0.86), RGB(0.82, 0.8, 0.76), .planks), RGB(0.9, 0.88, 0.82)),
        "tr": (w(RGB(0.94, 0.94, 0.98), RGB(0.15, 0.45, 0.65), .tiles), f(RGB(0.6, 0.15, 0.15), RGB(0.85, 0.6, 0.25), .carpet), RGB(0.2, 0.5, 0.6)),
        "eg": (w(RGB(0.88, 0.75, 0.52), RGB(0.78, 0.64, 0.42), .brick), f(RGB(0.78, 0.48, 0.32), RGB(0.68, 0.4, 0.26), .tiles), RGB(0.86, 0.72, 0.38)),
        "us": (w(RGB(0.68, 0.36, 0.28), RGB(0.86, 0.8, 0.74), .brick), f(RGB(0.78, 0.6, 0.4), RGB(0.66, 0.5, 0.32), .planks), RGB(0.18, 0.24, 0.45)),
        "ca": (w(RGB(0.72, 0.52, 0.32), RGB(0.58, 0.4, 0.24), .wood), f(RGB(0.88, 0.72, 0.5), RGB(0.76, 0.6, 0.4), .planks), RGB(0.7, 0.15, 0.15)),
        "mx": (w(RGB(0.95, 0.5, 0.62), RGB(0.85, 0.38, 0.52), .wainscot), f(RGB(0.95, 0.93, 0.88), RGB(0.2, 0.4, 0.7), .tiles), RGB(0.95, 0.55, 0.2)),
        "br": (w(RGB(0.62, 0.8, 0.58), RGB(0.95, 0.85, 0.3), .dots), f(RGB(0.55, 0.35, 0.2), RGB(0.45, 0.27, 0.15), .planks), RGB(0.3, 0.6, 0.35)),
        "au": (w(RGB(0.95, 0.88, 0.74), RGB(0.85, 0.78, 0.64), .plain), f(RGB(0.72, 0.5, 0.34), RGB(0.6, 0.4, 0.26), .planks), RGB(0.25, 0.6, 0.75)),
        "nz": (w(RGB(0.9, 0.88, 0.82), RGB(0.76, 0.72, 0.64), .wainscot), f(RGB(0.74, 0.58, 0.4), RGB(0.62, 0.48, 0.32), .planks), RGB(0.94, 0.92, 0.86)),
    ]

    private static let countryWalls = Dictionary(uniqueKeysWithValues: countryLooks.map { ("wall.\($0.key)", $0.value.wall) })
    private static let countryFloors = Dictionary(uniqueKeysWithValues: countryLooks.map { ("floor.\($0.key)", $0.value.floor) })
    private static let countryCurtains = Dictionary(uniqueKeysWithValues: countryLooks.map { ("curtain.\($0.key)", $0.value.curtain) })
}
