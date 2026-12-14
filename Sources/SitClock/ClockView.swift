// ClockView — หน้าจอหลัก: ห้องเต็มหน้า + การ์ดนาฬิกามุมขวาบน + แผงเตือนให้ลุกกลางล่าง
// ทุกขนาดคูณด้วย s (scale) เพื่อให้ย่อ/ขยายหน้าต่างหรือเต็มจอแล้วยังสวย

import SwiftUI
import SitCore

struct ClockView: View {
    @EnvironmentObject private var sit: SitTimer
    @Environment(\.openSettings) private var openSettings
    @AppStorage(Pref.theme) private var themeID = Theme.countryID
    @AppStorage(Pref.clockStyle) private var styleID = ClockStyle.minimal.id
    @AppStorage(Pref.petEnabled) private var petEnabled = false
    @AppStorage(Pref.pet) private var petID = Pet.cat.id
    @AppStorage(Pref.showSeconds) private var showSeconds = true
    @AppStorage(Pref.use24h) private var use24h = true
    @AppStorage(Pref.alwaysOnTop) private var alwaysOnTop = false

    /// บังคับโชว์แถบปุ่ม (ใช้ตอนเรนเดอร์ภาพพรีวิว)
    var forceControls = false
    /// ใช้ค่าเหล่านี้แทนที่ผู้ใช้ตั้งไว้ (ใช้ตอนเรนเดอร์ภาพพรีวิว)
    var themeOverride: Theme? = nil
    var styleOverride: ClockStyle? = nil
    var petOverride: Pet? = nil
    /// false = วาดนิ่ง ไม่มี TimelineView (ImageRenderer ต้องการ)
    var animated = true

    // สถานะของหน้าจอ (ใช้ ObservableObject แทน @State เพื่อให้ build ได้ด้วย Command Line Tools อย่างเดียว)
    @StateObject private var ui = ClockUIState()

    private var theme: Theme { themeOverride ?? Theme.card(themeID, country: sit.room.country) }
    private var style: ClockStyle { styleOverride ?? ClockStyle.named(styleID) }

    // แถบปุ่มจะโผล่เมื่อขยับเมาส์ และหายไปเองใน 3 วินาที
    private var controlsVisible: Bool {
        forceControls || (ui.hovering && sit.now.timeIntervalSince(ui.lastMove) < 3)
    }

    // สีสถานะ: ปกติ → ใกล้หมด (80%) → หมดเวลา
    private var statusColor: Color {
        if sit.isAlerting { return theme.alert }
        return sit.progress >= 0.8 ? theme.warn : theme.accent
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let s = max(0.45, min(w / 760, h / 460))
            let compact = w < 560 || h < 340

            ZStack {
                RoomScene(room: sit.room, date: sit.now, animated: animated,
                          editing: sit.editingRoom, selected: sit.editingSlot,
                          onSelect: { slot in sit.editingSlot = sit.editingSlot == slot ? nil : slot },
                          onToggle: { sit.toggle($0) })
                // ตอนเตือนให้ลุก ห้องมืดลงนิดหน่อย
                Color.black.opacity(sit.isAlerting && !sit.editingRoom ? 0.32 : 0).allowsHitTesting(false)
            }
            .frame(width: w, height: h)
            // สัตว์เลี้ยงเดินอยู่บนพื้นห้อง
            .overlay(alignment: .bottomLeading) {
                if let pet = petOverride ?? (petEnabled ? Pet.named(petID) : nil) {
                    PetStage(pet: pet, phase: sit.phase, now: sit.now, theme: theme, scale: s, width: w)
                        .padding(.bottom, 8 * s)
                }
            }
            // การ์ดนาฬิกามุมขวาบน (ตอนแต่งห้องจางลงและคลิกทะลุได้ จะได้เห็นช่องข้างหลัง)
            .overlay(alignment: .topTrailing) {
                clockCard(s, compact: compact)
                    .opacity(sit.editingRoom ? 0.35 : 1)
                    .allowsHitTesting(!sit.editingRoom)
                    .frame(width: max(150, w * 0.29))
                    .padding(.top, 12 * s)
                    .padding(.trailing, 14 * s)
            }
            // ปุ่มเหรียญ + ตั้งค่า มุมซ้ายบน
            .overlay(alignment: .topLeading) {
                HStack(spacing: 8 * s) {
                    roomButton(s)
                    editButton(s)
                    settingsButton(s)
                }
                .opacity(controlsVisible ? 1 : 0.7)
                .padding(.top, 12 * s)
                .padding(.leading, max(14 * s, 78))   // เว้นที่ให้ปุ่มสัญญาณไฟของหน้าต่าง
            }
            // โหมดแต่งห้อง: แถบบอกวิธีใช้ด้านบน + แผงเลือกแบบเลื่อนขึ้นจากด้านล่าง
            .overlay(alignment: .top) {
                if sit.editingRoom {
                    EditBanner(coins: sit.room.coins) { sit.editingRoom = false }
                        .padding(.top, compact ? 44 : 10)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .overlay(alignment: .bottom) {
                if sit.editingRoom, let slot = sit.editingSlot {
                    SlotPicker(slot: slot, width: w - 24, staticLayout: !animated) { sit.editingSlot = nil }
                        .padding(.horizontal, 12)
                        .padding(.bottom, 10)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            // แผงเตือนกลางล่าง + แถบปุ่ม
            .overlay(alignment: .bottom) {
                if !sit.editingRoom {
                VStack(spacing: 10 * s) {
                    controlBar(s)
                        .opacity(controlsVisible ? 1 : 0)
                        .offset(y: controlsVisible ? 0 : 10)
                        .allowsHitTesting(controlsVisible)
                    if sit.isAlerting {
                        standUpPanel(s, compact: compact)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 16 * s)
                .padding(.bottom, 14 * s)
                }
            }
        }
        .ignoresSafeArea()
        .frame(minWidth: 400, minHeight: 260)
        .foregroundStyle(theme.text)
        .animation(.easeInOut(duration: 0.6), value: sit.isAlerting)
        .animation(.easeInOut(duration: 0.25), value: sit.editingRoom)
        .animation(.easeInOut(duration: 0.25), value: sit.editingSlot)
        .animation(.easeInOut(duration: 0.6), value: themeID)
        .animation(.easeInOut(duration: 0.4), value: styleID)
        .animation(.easeOut(duration: 0.25), value: controlsVisible)
        .onContinuousHover { phase in
            switch phase {
            case .active: ui.hovering = true; ui.lastMove = Date()
            case .ended: ui.hovering = false
            }
        }
        .background(WindowAccessor(alwaysOnTop: alwaysOnTop, showButtons: controlsVisible))
    }

    // MARK: การ์ดนาฬิกา

    private func clockCard(_ s: CGFloat, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6 * s) {
            if !compact {
                Text(Self.thaiDate.string(from: sit.now))
                    .font(.system(size: 13 * s, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            timeDisplay(s, compact: compact)
            if !compact { sitSummary(s) }
            ProgressCapsule(value: sit.progress, color: statusColor, track: theme.text.opacity(0.14), height: 7 * s)
            if !compact {
                HStack(spacing: 6 * s) {
                    Label("ลุกวันนี้ \(sit.breaksToday) ครั้ง", systemImage: "figure.walk")
                        .font(.system(size: 11 * s, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Spacer(minLength: 0)
                    if sit.canStandUpNow {
                        Button { sit.standUpNow() } label: { Label("ลุกเลย", systemImage: "figure.walk") }
                            .buttonStyle(PillButtonStyle(filled: false, color: statusColor, theme: theme, scale: s * 0.66))
                            .help("พักตอนนี้เลย (⌘L)")
                    }
                }
            }
        }
        .padding(.horizontal, 14 * s)
        .padding(.vertical, 12 * s)
        .background(cardBackground(s))
        .environment(\.colorScheme, theme.isDark ? .dark : .light)
    }

    private func sitSummary(_ s: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4 * s) {
            Group {
                switch sit.phase {
                case .paused: Text("หยุดชั่วคราว")
                case .standUp: Text("ถึงเวลาลุกแล้ว").foregroundStyle(theme.alert)
                case .onBreak: Text("พักมา \(Fmt.mmss(sit.breakElapsed))").monospacedDigit()
                case .sitting: Text("นั่งมาแล้ว \(Int(sit.sittingElapsed / 60)) นาที")
                }
            }
            .fontWeight(.semibold)
            Spacer(minLength: 4 * s)
            if sit.phase == .sitting || sit.phase == .paused {
                (Text("ลุกในอีก ").foregroundStyle(theme.secondary)
                 + Text(Fmt.mmss(sit.remaining)).monospacedDigit().fontWeight(.semibold))
            }
        }
        .font(.system(size: 12 * s, design: .rounded))
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }

    private func timeDisplay(_ s: CGFloat, compact: Bool) -> some View {
        let c = Calendar.current.dateComponents([.hour, .minute, .second], from: sit.now)
        var hour = c.hour ?? 0
        let ampm = hour < 12 ? "AM" : "PM"
        if !use24h { hour = hour % 12 == 0 ? 12 : hour % 12 }
        let hh = use24h ? String(format: "%02d", hour) : "\(hour)"
        let mm = String(format: "%02d", c.minute ?? 0)
        let ss = String(format: "%02d", c.second ?? 0)
        let colonOn = (c.second ?? 0) % 2 == 0

        let k: CGFloat = (compact ? 0.62 : 1) * style.size
        let ink = style.fill(theme: theme, status: statusColor)

        return HStack(alignment: .firstTextBaseline, spacing: 6 * s * k) {
            (Text(hh)
             + Text(":").foregroundStyle(ink.opacity(colonOn ? 0.85 : 0.25))
             + Text(mm))
                .font(.system(size: 64 * s * k, weight: style.weight, design: style.design))
                .foregroundStyle(ink)
                .shadow(color: style.glow ? statusColor.opacity(0.75) : .clear, radius: 12 * s)
                .shadow(color: style.glow ? statusColor.opacity(0.35) : .clear, radius: 4 * s)
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.snappy, value: mm)

            if showSeconds || !use24h {
                VStack(alignment: .leading, spacing: 0) {
                    if showSeconds {
                        Text(ss)
                            .font(.system(size: 20 * s * k, weight: style.secondsWeight, design: style.design))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .animation(.snappy, value: ss)
                    }
                    if !use24h {
                        Text(ampm).font(.system(size: 10 * s * k, weight: .semibold, design: style.design))
                    }
                }
                .foregroundStyle(theme.secondary)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.4)
    }

    /// การ์ดโปร่งแสง: สีจากธีม + เบลอห้องด้านหลัง อ่านออกทั้งบนผนังสีอ่อนและสีเข้ม
    private func cardBackground(_ s: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
        return shape.fill(.ultraThinMaterial)
            .overlay(shape.fill(LinearGradient(colors: theme.background, startPoint: .topLeading, endPoint: .bottomTrailing))
                .opacity(0.72))
            .overlay(shape.strokeBorder(theme.text.opacity(0.12), lineWidth: 1))
            .shadow(color: .black.opacity(0.22), radius: 10 * s, y: 4 * s)
    }

    // MARK: แผงเตือนให้ลุก

    private func standUpPanel(_ s: CGFloat, compact: Bool) -> some View {
        let standing = sit.phase == .standUp
        return VStack(spacing: 12 * s) {
            HStack(spacing: 14 * s) {
                Image(systemName: "figure.walk")
                    .font(.system(size: 32 * s, weight: .semibold))
                    .foregroundStyle(theme.alert)
                    .symbolEffect(.bounce, value: Int(sit.now.timeIntervalSince1970) / 2)
                VStack(alignment: .leading, spacing: 2 * s) {
                    Text(standing ? "ลุกได้แล้ว!" : "พักอยู่ เยี่ยมมาก")
                        .font(.system(size: 24 * s, weight: .bold, design: .rounded))
                    if !compact {
                        Text(standing ? "นั่งครบ \(sit.durationMinutes) นาทีแล้ว ยืดเส้นยืดสายกันหน่อย"
                                      : "พักมาแล้ว \(Fmt.mmss(sit.breakElapsed))")
                            .font(.system(size: 13 * s, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.secondary)
                            .monospacedDigit()
                    }
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8 * s) {
                ForEach(Array(sit.checklistItems.enumerated()), id: \.offset) { i, title in
                    if !title.trimmingCharacters(in: .whitespaces).isEmpty {
                        ChecklistChip(title: title, done: sit.isChecked(i),
                                      theme: theme, scale: s * (compact ? 0.8 : 0.9)) { sit.toggleCheck(i) }
                    }
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 10 * s) {
                if standing, sit.rules.repeatMinutes > 0, !compact {
                    Text("เตือนอีกครั้งใน \(Fmt.mmss(sit.nextAlertIn))")
                        .font(.system(size: 12 * s, design: .rounded))
                        .foregroundStyle(theme.secondary)
                        .monospacedDigit()
                }
                Spacer(minLength: 0)
                if standing {
                    Button("รับทราบ ✋") { sit.acknowledge() }
                        .buttonStyle(PillButtonStyle(filled: false, color: theme.alert, theme: theme, scale: s * 0.9))
                }
                Button { sit.backToSeat() } label: {
                    HStack(spacing: 8 * s) {
                        Text("กลับมานั่งแล้ว")
                        if sit.hotKeyEnabled && !compact { Text("⌃⌥S").opacity(0.55) }
                    }
                }
                .buttonStyle(PillButtonStyle(filled: true, color: theme.alert, theme: theme, scale: s * 0.9))
            }
        }
        .padding((compact ? 12 : 18) * s)
        .frame(maxWidth: 600 * s)
        .background(cardBackground(s))
        .environment(\.colorScheme, theme.isDark ? .dark : .light)
    }

    // MARK: แถบปุ่มด้านล่าง

    private func controlBar(_ s: CGFloat) -> some View {
        HStack(spacing: 2 * s) {
            timerButtons(s)
            Rectangle().fill(theme.text.opacity(0.15)).frame(width: 1, height: 18 * s).padding(.horizontal, 4 * s)
            windowButtons(s)
        }
        .foregroundStyle(theme.text)
        .padding(5 * s)
        .background(Capsule().fill(.ultraThinMaterial))
        .background(Capsule().fill(theme.isDark ? Color.black.opacity(0.35) : Color.white.opacity(0.65)))
        .overlay(Capsule().strokeBorder(theme.text.opacity(0.1), lineWidth: 1))
        .environment(\.colorScheme, theme.isDark ? .dark : .light)
    }

    @ViewBuilder
    private func timerButtons(_ s: CGFloat) -> some View {
        let paused = sit.phase == .paused
        IconButton(icon: "figure.walk", help: "ลุกเลย (⌘L)", scale: s) { sit.standUpNow() }
            .disabled(!sit.canStandUpNow)
            .opacity(sit.canStandUpNow ? 1 : 0.35)
        IconButton(icon: "chair.fill", help: "กลับมานั่งแล้ว (⌃⌥S)", scale: s) { sit.backToSeat() }
        IconButton(icon: paused ? "play.fill" : "pause.fill", help: paused ? "ทำต่อ" : "พักชั่วคราว", scale: s) {
            sit.togglePause()
        }
        .disabled(sit.isAlerting)
        .opacity(sit.isAlerting ? 0.35 : 1)
        IconButton(icon: "arrow.counterclockwise", help: "รีเซ็ต", scale: s) { sit.reset() }
    }

    @ViewBuilder
    private func windowButtons(_ s: CGFloat) -> some View {
        IconButton(icon: alwaysOnTop ? "pin.fill" : "pin", help: "ลอยอยู่เหนือหน้าต่างอื่น", scale: s) {
            alwaysOnTop.toggle()
        }
        IconButton(icon: "arrow.up.left.and.arrow.down.right", help: "เต็มจอ", scale: s) {
            NSApp.keyWindow?.toggleFullScreen(nil)
        }
    }

    // MARK: ปุ่มมุมซ้ายบน

    private func chip<Content: View>(_ s: CGFloat, @ViewBuilder _ content: () -> Content) -> some View {
        content()
            .font(.system(size: 13 * s, weight: .semibold, design: .rounded))
            .padding(.horizontal, 12 * s)
            .frame(height: 34 * s)
            .background(Capsule().fill(.ultraThinMaterial))
            .background(Capsule().fill(theme.isDark ? Color.black.opacity(0.3) : Color.white.opacity(0.6)))
            .overlay(Capsule().strokeBorder(theme.text.opacity(0.1), lineWidth: 1))
            .contentShape(Capsule())
            .environment(\.colorScheme, theme.isDark ? .dark : .light)
    }

    /// ปุ่มเหรียญ (+N ตอนเพิ่งได้) กดแล้วเข้าโหมดแต่งห้อง
    private func roomButton(_ s: CGFloat) -> some View {
        Button { sit.editingRoom.toggle() } label: {
            chip(s) {
                HStack(spacing: 5 * s) {
                    Text("🪙").font(.system(size: 12 * s))
                    Text("\(sit.room.coins)").monospacedDigit()
                    if let r = sit.lastReward, sit.now.timeIntervalSince(r.at) < 6 {
                        Text("+\(r.amount)").foregroundStyle(.green)
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(theme.text)
        .help("เหรียญที่มี · กดเพื่อแต่งห้อง (⌘E)")
    }

    private func editButton(_ s: CGFloat) -> some View {
        Button { sit.editingRoom.toggle() } label: {
            Image(systemName: sit.editingRoom ? "checkmark" : "paintbrush.fill")
                .font(.system(size: 14 * s, weight: .medium))
                .frame(width: 34 * s, height: 34 * s)
                .background(Circle().fill(.ultraThinMaterial))
                .background(Circle().fill(sit.editingRoom ? Color.accentColor.opacity(0.6)
                                          : theme.isDark ? Color.black.opacity(0.3) : Color.white.opacity(0.6)))
                .overlay(Circle().strokeBorder(theme.text.opacity(0.1), lineWidth: 1))
                .contentShape(Circle())
                .environment(\.colorScheme, theme.isDark ? .dark : .light)
        }
        .buttonStyle(.plain)
        .foregroundStyle(theme.text)
        .help(sit.editingRoom ? "แต่งเสร็จแล้ว (⌘E)" : "แต่งห้อง (⌘E)")
    }

    private func settingsButton(_ s: CGFloat) -> some View {
        Button { openSettings() } label: {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 15 * s, weight: .medium))
                .frame(width: 34 * s, height: 34 * s)
                .background(Circle().fill(.ultraThinMaterial))
                .background(Circle().fill(theme.isDark ? Color.black.opacity(0.3) : Color.white.opacity(0.6)))
                .overlay(Circle().strokeBorder(theme.text.opacity(0.1), lineWidth: 1))
                .contentShape(Circle())
                .environment(\.colorScheme, theme.isDark ? .dark : .light)
        }
        .buttonStyle(.plain)
        .foregroundStyle(theme.text)
        .help("ตั้งค่า (⌘,)")
    }

    // วันที่ภาษาไทย เช่น "วันพฤหัสบดีที่ 11 ธันวาคม"
    private static let thaiDate: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "th_TH")
        f.dateFormat = "EEEE'ที่' d MMMM"
        return f
    }()
}

/// สถานะชั่วคราวของหน้าจอ (เมาส์ชี้อยู่ไหม)
final class ClockUIState: ObservableObject {
    @Published var hovering = false
    @Published var lastMove = Date.distantPast
}
