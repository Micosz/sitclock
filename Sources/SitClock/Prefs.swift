// คีย์การตั้งค่าใน UserDefaults รวมไว้ที่เดียว (พิมพ์ผิดจะได้ไม่เงียบ)

enum Pref {
    static let duration = "durationMinutes"
    static let repeatMinutes = "repeatMinutes"
    static let awayMinutes = "awayMinutes"
    static let checklist = "checklistItems"
    static let alertSound = "alertSound"
    static let hotKey = "hotKeyEnabled"
    static let theme = "theme"
    static let clockStyle = "clockStyle"
    static let petEnabled = "petEnabled"
    static let pet = "pet"
    static let room = "roomState"
    static let roommateTalks = "roommateTalks"
    static let showSeconds = "showSeconds"
    static let use24h = "use24h"
    static let alwaysOnTop = "alwaysOnTop"
}
