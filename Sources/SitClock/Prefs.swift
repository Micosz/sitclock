// คีย์การตั้งค่าใน UserDefaults รวมไว้ที่เดียว (พิมพ์ผิดจะได้ไม่เงียบ)

enum Pref {
    static let duration = "durationMinutes"
    static let theme = "theme"
    static let showSeconds = "showSeconds"
    static let use24h = "use24h"
    static let alwaysOnTop = "alwaysOnTop"
}
