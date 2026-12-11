// PreviewRenderer — เรนเดอร์หน้าจอแต่ละสถานะเป็น PNG (ใช้ทำภาพใน README)
// รัน: SitClock.app/Contents/MacOS/SitClock --render-preview docs/

import SwiftUI
import SitCore

@MainActor
enum PreviewRenderer {
    private struct Shot {
        let name: String
        let phase: SitPhase
        let theme: String
        var style = "minimal"
        var pet: String? = nil
        var remaining: TimeInterval = 17 * 60 + 24
        var controls = false
    }

    static func run(outputDir: String) {
        // เวลาตัวอย่าง: 14:32:08
        let c = DateComponents(year: 2026, month: 12, day: 11, hour: 14, minute: 32, second: 8)
        let date = Calendar(identifier: .gregorian).date(from: c) ?? Date()

        let shots = [
            Shot(name: "sitting-midnight", phase: .sitting, theme: "midnight"),
            Shot(name: "standup-midnight", phase: .standUp, theme: "midnight"),
            Shot(name: "break-dusk", phase: .onBreak, theme: "dusk"),
            Shot(name: "sitting-paper", phase: .sitting, theme: "paper", remaining: 6 * 60 + 40),
            Shot(name: "sitting-forest", phase: .sitting, theme: "forest"),
            Shot(name: "style-neon-ocean", phase: .sitting, theme: "ocean", style: "neon", controls: true),
            Shot(name: "style-digital-graphite", phase: .sitting, theme: "graphite", style: "digital", remaining: 6 * 60 + 40),
            Shot(name: "style-classic-sakura", phase: .sitting, theme: "sakura", style: "classic"),
            Shot(name: "style-bold-mono", phase: .sitting, theme: "mono", style: "bold"),
            Shot(name: "style-gradient-dusk", phase: .standUp, theme: "dusk", style: "gradient"),
            Shot(name: "country-thailand", phase: .sitting, theme: "thailand", style: "classic", pet: "dog"),
            Shot(name: "country-japan", phase: .standUp, theme: "japan", style: "bold", pet: "buddy"),
            Shot(name: "country-korea", phase: .paused, theme: "korea", pet: "cat"),
            Shot(name: "country-france", phase: .onBreak, theme: "france", style: "neon", pet: "rabbit"),
        ]

        let dir = URL(fileURLWithPath: outputDir, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        for shot in shots {
            let timer = SitTimer.preview(shot.phase, remaining: shot.remaining, at: date)
            let view = ClockView(forceControls: shot.controls, themeOverride: Theme.named(shot.theme),
                                 styleOverride: ClockStyle.named(shot.style),
                                 petOverride: shot.pet.map(Pet.named))
                .environmentObject(timer)
                .frame(width: 760, height: 460)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .compositingGroup()
                .shadow(color: .black.opacity(0.35), radius: 24, y: 12)
                .padding(48)

            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            guard let cg = renderer.cgImage,
                  let png = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else { continue }
            try? png.write(to: dir.appendingPathComponent("\(shot.name).png"))
            print("rendered \(shot.name).png")
        }
    }
}
