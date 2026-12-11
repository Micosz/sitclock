// Components — ชิ้นส่วน UI ย่อย ๆ ที่ ClockView ใช้

import SwiftUI
import SitCore

/// หลอดแสดงเวลานั่ง
struct ProgressCapsule: View {
    var value: Double
    var color: Color
    var track: Color
    var height: CGFloat

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(LinearGradient(colors: [color.opacity(0.65), color],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(height, g.size.width * value))
                    .shadow(color: color.opacity(0.55), radius: height * 0.9)
            }
        }
        .frame(height: height)
        .animation(.easeInOut(duration: 0.8), value: value)
    }
}

/// ปุ่มติ๊กรายการท่ายืดเส้น
struct ChecklistChip: View {
    let title: String
    let done: Bool
    let theme: Theme
    let scale: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7 * scale) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(done ? theme.alert : theme.secondary)
                Text(title).strikethrough(done, color: theme.text.opacity(0.4))
            }
            .font(.system(size: 13.5 * scale, weight: .medium, design: .rounded))
            .padding(.horizontal, 13 * scale)
            .padding(.vertical, 8 * scale)
            .background(Capsule().fill(done ? theme.alert.opacity(0.2) : theme.faint))
            .overlay(Capsule().strokeBorder(done ? theme.alert.opacity(0.55) : theme.text.opacity(0.1), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .animation(.spring(duration: 0.3), value: done)
    }
}

/// ปุ่มทรงแคปซูล (แบบทึบ / แบบโปร่ง)
struct PillButtonStyle: ButtonStyle {
    let filled: Bool
    let color: Color
    let theme: Theme
    let scale: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14.5 * scale, weight: .semibold, design: .rounded))
            .padding(.horizontal, 18 * scale)
            .padding(.vertical, 10 * scale)
            .foregroundStyle(filled ? (theme.isDark ? Color.black.opacity(0.85) : .white) : color)
            .background(Capsule().fill(filled ? color : color.opacity(0.13)))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .contentShape(Capsule())
    }
}

/// ปุ่มไอคอนในแถบด้านล่าง (มีไฮไลต์ตอนเอาเมาส์ชี้)
struct IconButton: View {
    let icon: String
    let help: String
    let scale: CGFloat
    let action: () -> Void
    @StateObject private var hover = HoverState()

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14 * scale, weight: .medium))
                .frame(width: 34 * scale, height: 30 * scale)
                .background(Capsule().fill(Color.primary.opacity(hover.on ? 0.12 : 0)))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .help(help)
        .onHover { hover.on = $0 }
    }
}

final class HoverState: ObservableObject {
    @Published var on = false
}

/// หน้าตั้งค่า (popover)
struct SettingsPanel: View {
    @EnvironmentObject private var sit: SitTimer
    @AppStorage(Pref.theme) private var themeID = Theme.midnight.id
    @AppStorage(Pref.showSeconds) private var showSeconds = true
    @AppStorage(Pref.use24h) private var use24h = true
    @AppStorage(Pref.alwaysOnTop) private var alwaysOnTop = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("ตั้งค่า").font(.headline)

            VStack(alignment: .leading, spacing: 6) {
                Text("นั่งรอบละ").font(.subheadline).foregroundStyle(.secondary)
                Picker("นั่งรอบละ", selection: $sit.durationMinutes) {
                    ForEach(SitConfig.durationChoices, id: \.self) { Text("\($0) นาที").tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("ธีม").font(.subheadline).foregroundStyle(.secondary)
                HStack(spacing: 12) {
                    ForEach(Theme.all) { t in
                        Button { themeID = t.id } label: {
                            VStack(spacing: 5) {
                                Circle()
                                    .fill(LinearGradient(colors: t.background, startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .overlay(Circle().fill(t.accent).frame(width: 9, height: 9))
                                    .overlay(Circle().strokeBorder(themeID == t.id ? Color.accentColor : Color.secondary.opacity(0.3),
                                                                   lineWidth: themeID == t.id ? 2.5 : 1))
                                    .frame(width: 30, height: 30)
                                Text(t.name).font(.caption2)
                                    .foregroundStyle(themeID == t.id ? .primary : .secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Toggle("แสดงวินาที", isOn: $showSeconds)
                Toggle("แบบ 24 ชั่วโมง", isOn: $use24h)
                Toggle("ลอยอยู่เหนือหน้าต่างอื่น", isOn: $alwaysOnTop)
            }
            .toggleStyle(.switch)
            .controlSize(.small)

            Divider()
            Label("⌃⌥S = กลับมานั่งแล้ว (กดได้จากทุกแอป)", systemImage: "keyboard")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(width: 310)
    }
}

/// ปรับแต่ง NSWindow ที่ SwiftUI ไม่มีให้: ลากได้ทั้งหน้าต่าง, ลอยบนสุด, ซ่อนปุ่มสัญญาณไฟ
struct WindowAccessor: NSViewRepresentable {
    var alwaysOnTop: Bool
    var showButtons: Bool

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        DispatchQueue.main.async {
            guard let w = view.window else { return }
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isMovableByWindowBackground = true
            w.level = alwaysOnTop ? .floating : .normal
            w.collectionBehavior.insert(.fullScreenPrimary)
            for kind in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
                w.standardWindowButton(kind)?.animator().alphaValue = showButtons ? 1 : 0
            }
        }
    }
}
