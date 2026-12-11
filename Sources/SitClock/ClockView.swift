// ClockView — หน้าจอหลัก: นาฬิกาตัวใหญ่ + การ์ดเวลานั่ง + แผงเตือนให้ลุก
// ทุกขนาดคูณด้วย s (scale) เพื่อให้ย่อ/ขยายหน้าต่างหรือเต็มจอแล้วยังสวย

import SwiftUI
import SitCore

struct ClockView: View {
    @EnvironmentObject private var sit: SitTimer
    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow
    @AppStorage(Pref.theme) private var themeID = Theme.midnight.id
    @AppStorage(Pref.clockStyle) private var styleID = ClockStyle.minimal.id
    @AppStorage(Pref.petEnabled) private var petEnabled = false
    @AppStorage(Pref.pet) private var petID = Pet.cat.id
    @AppStorage(Pref.showSeconds) private var showSeconds = true
    @AppStorage(Pref.use24h) private var use24h = true
    @AppStorage(Pref.alwaysOnTop) private var alwaysOnTop = false

    /// บังคับโชว์แถบปุ่ม (ใช้ตอนเรนเดอร์ภาพพรีวิว)
    var forceControls = false
    /// ใช้ธีมนี้แทนค่าที่ผู้ใช้ตั้งไว้ (ใช้ตอนเรนเดอร์ภาพพรีวิว)
    var themeOverride: Theme? = nil
    var styleOverride: ClockStyle? = nil
    var petOverride: Pet? = nil

    // สถานะของหน้าจอ (ใช้ ObservableObject แทน @State เพื่อให้ build ได้ด้วย Command Line Tools อย่างเดียว)
    @StateObject private var ui = ClockUIState()

    private var theme: Theme { themeOverride ?? Theme.named(themeID) }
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
            let s = max(0.45, min(geo.size.width / 760, geo.size.height / 460))
            ZStack {
                background
                motif(s).allowsHitTesting(false)
                glow(s)

                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    Text(Self.thaiDate.string(from: sit.now))
                        .font(.system(size: 17 * s, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.secondary)
                        .tracking(0.4)
                    timeDisplay(s)
                    Spacer().frame(height: (sit.isAlerting ? 14 : 22) * s)
                    Group {
                        if sit.isAlerting { standUpPanel(s) } else { sitPanel(s) }
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    Spacer(minLength: 0)
                    Spacer().frame(height: (sit.isAlerting ? 12 : 40) * s) // เว้นที่ให้แถบปุ่ม
                }
                .padding(.horizontal, 32 * s)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .overlay(alignment: .bottom) { motifBand(s).allowsHitTesting(false) }
            // สัตว์เลี้ยงเดินอยู่บนพื้นของหน้าต่าง
            .overlay(alignment: .bottomLeading) {
                if let pet = petOverride ?? (petEnabled ? Pet.named(petID) : nil) {
                    PetStage(pet: pet, phase: sit.phase, now: sit.now, theme: theme, scale: s,
                             width: geo.size.width)
                        .padding(.bottom, (theme.motif == nil ? 10 : 20) * s)
                }
            }
            .overlay(alignment: .bottom) {
                controlBar(s)
                    .opacity(controlsVisible ? 1 : 0)
                    .offset(y: controlsVisible ? 0 : 10)
                    .allowsHitTesting(controlsVisible)
                    .padding(.bottom, 16 * s)
            }
            // ปุ่มตั้งค่ามุมขวาบน เห็นตลอด (จางลงตอนไม่ได้ขยับเมาส์)
            .overlay(alignment: .topTrailing) {
                HStack(spacing: 8 * s) {
                    roomButton(s)
                    settingsButton(s)
                }
                    .opacity(controlsVisible ? 0.95 : 0.45)
                    .padding(.top, 12 * s)
                    .padding(.trailing, 14 * s)
            }
        }
        .ignoresSafeArea()
        .frame(minWidth: 400, minHeight: 260)
        .foregroundStyle(theme.text)
        .preferredColorScheme(theme.isDark ? .dark : .light)
        .animation(.easeInOut(duration: 0.6), value: sit.isAlerting)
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

    // MARK: พื้นหลัง

    private var background: some View {
        ZStack {
            LinearGradient(colors: theme.background, startPoint: .topLeading, endPoint: .bottomTrailing)
            LinearGradient(colors: theme.alertBackground, startPoint: .topLeading, endPoint: .bottomTrailing)
                .opacity(sit.isAlerting ? 1 : 0)
        }
    }

    /// ลวดลายของธีมประเทศ
    @ViewBuilder
    private func motif(_ s: CGFloat) -> some View {
        switch theme.motif {
        case .sun(let color)?:
            Circle().fill(color.opacity(0.08))
                .frame(width: 320 * s, height: 320 * s)
                .offset(y: -40 * s)
        case .yinYang(let top, let bottom)?:
            Circle()
                .fill(LinearGradient(stops: [.init(color: top, location: 0.5), .init(color: bottom, location: 0.5)],
                                     startPoint: .top, endPoint: .bottom))
                .opacity(0.07)
                .rotationEffect(.degrees(-30))
                .frame(width: 320 * s, height: 320 * s)
                .offset(y: -40 * s)
        default:
            EmptyView()
        }
    }

    /// แถบธงที่ขอบล่าง (ธีมไทย / ฝรั่งเศส)
    @ViewBuilder
    private func motifBand(_ s: CGFloat) -> some View {
        switch theme.motif {
        case .stripes(let colors, let weights)?:
            let total = weights.reduce(0, +)
            VStack(spacing: 0) {
                ForEach(colors.indices, id: \.self) { i in
                    colors[i].frame(height: 14 * s * weights[i] / total)
                }
            }
        case .tricolor(let colors)?:
            HStack(spacing: 0) { ForEach(colors.indices, id: \.self) { colors[$0] } }
                .frame(height: 8 * s)
        default:
            EmptyView()
        }
    }

    // แสงฟุ้งด้านหลัง เปลี่ยนสีตามสถานะ และ "หายใจ" ตอนเตือน
    private func glow(_ s: CGFloat) -> some View {
        let breathe = sit.phase == .standUp && Int(sit.now.timeIntervalSince1970) % 2 == 0
        return Circle()
            .fill(RadialGradient(colors: [statusColor.opacity(theme.isDark ? 0.24 : 0.18), .clear],
                                 center: .center, startRadius: 0, endRadius: 330 * s))
            .frame(width: 660 * s, height: 660 * s)
            .scaleEffect(breathe ? 1.15 : 1)
            .offset(y: 150 * s)
            .animation(.easeInOut(duration: 1), value: breathe)
            .animation(.easeInOut(duration: 0.8), value: statusColor)
            .allowsHitTesting(false)
    }

    // MARK: นาฬิกา

    private func timeDisplay(_ s: CGFloat) -> some View {
        let c = Calendar.current.dateComponents([.hour, .minute, .second], from: sit.now)
        var hour = c.hour ?? 0
        let ampm = hour < 12 ? "AM" : "PM"
        if !use24h { hour = hour % 12 == 0 ? 12 : hour % 12 }
        let hh = use24h ? String(format: "%02d", hour) : "\(hour)"
        let mm = String(format: "%02d", c.minute ?? 0)
        let ss = String(format: "%02d", c.second ?? 0)
        let colonOn = (c.second ?? 0) % 2 == 0

        // ตอนแผงเตือนขึ้น ย่อนาฬิกาลงให้มีที่ว่าง
        let k: CGFloat = (sit.isAlerting ? 0.68 : 1) * style.size
        let ink = style.fill(theme: theme, status: statusColor)

        return HStack(alignment: .firstTextBaseline, spacing: 12 * s * k) {
            (Text(hh)
             + Text(":").foregroundStyle(ink.opacity(colonOn ? 0.85 : 0.25))
             + Text(mm))
                .font(.system(size: 172 * s * k, weight: style.weight, design: style.design))
                .foregroundStyle(ink)
                .shadow(color: style.glow ? statusColor.opacity(0.75) : .clear, radius: 22 * s)
                .shadow(color: style.glow ? statusColor.opacity(0.35) : .clear, radius: 6 * s)
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.snappy, value: mm)

            if showSeconds || !use24h {
                VStack(alignment: .leading, spacing: 0) {
                    if showSeconds {
                        Text(ss)
                            .font(.system(size: 46 * s * k, weight: style.secondsWeight, design: style.design))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .animation(.snappy, value: ss)
                    }
                    if !use24h {
                        Text(ampm).font(.system(size: 18 * s * k, weight: .semibold, design: style.design))
                    }
                }
                .foregroundStyle(theme.secondary)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.4)
    }

    // MARK: การ์ดเวลานั่ง (ตอนปกติ)

    private func sitPanel(_ s: CGFloat) -> some View {
        VStack(spacing: 14 * s) {
            HStack(alignment: .firstTextBaseline) {
                Label {
                    Text(sit.phase == .paused ? "หยุดชั่วคราว" : "นั่งมาแล้ว \(Int(sit.sittingElapsed / 60)) นาที")
                } icon: {
                    Image(systemName: sit.phase == .paused ? "pause.circle.fill" : "chair.fill")
                        .foregroundStyle(statusColor)
                }
                .font(.system(size: 15 * s, weight: .semibold, design: .rounded))

                Spacer()

                (Text("ลุกในอีก  ").foregroundStyle(theme.secondary)
                 + Text(Fmt.mmss(sit.remaining)).monospacedDigit().fontWeight(.semibold))
                    .font(.system(size: 15 * s, design: .rounded))

                // อยากลุกเองก่อนครบเวลา
                Button { sit.standUpNow() } label: {
                    Label("ลุกเลย", systemImage: "figure.walk")
                }
                .buttonStyle(PillButtonStyle(filled: false, color: statusColor, theme: theme, scale: s * 0.78))
                .help("พักตอนนี้เลย (⌘L)")
                .padding(.leading, 6 * s)
            }

            ProgressCapsule(value: sit.progress, color: statusColor, track: theme.faint, height: 10 * s)

            HStack(spacing: 0) {
                stat(s, icon: "figure.walk", label: "ลุกวันนี้", value: "\(sit.breaksToday) ครั้ง")
                Spacer()
                stat(s, icon: "hourglass", label: "นั่งรวมวันนี้", value: Fmt.hoursMinutes(sit.sittingToday))
                Spacer()
                stat(s, icon: "timer", label: "รอบละ", value: "\(sit.durationMinutes) นาที")
            }
        }
        .padding(20 * s)
        .frame(maxWidth: 560 * s)
        .background(card(s))
    }

    private func stat(_ s: CGFloat, icon: String, label: String, value: String) -> some View {
        HStack(spacing: 6 * s) {
            Image(systemName: icon).foregroundStyle(theme.secondary)
            Text(label).foregroundStyle(theme.secondary)
            Text(value).fontWeight(.semibold)
        }
        .font(.system(size: 12.5 * s, design: .rounded))
    }

    // MARK: แผงเตือนให้ลุก

    private func standUpPanel(_ s: CGFloat) -> some View {
        let standing = sit.phase == .standUp
        return VStack(spacing: 16 * s) {
            HStack(spacing: 16 * s) {
                Image(systemName: "figure.walk")
                    .font(.system(size: 40 * s, weight: .semibold))
                    .foregroundStyle(theme.alert)
                    .symbolEffect(.bounce, value: Int(sit.now.timeIntervalSince1970) / 2)
                VStack(alignment: .leading, spacing: 3 * s) {
                    Text(standing ? "ลุกได้แล้ว!" : "พักอยู่ เยี่ยมมาก")
                        .font(.system(size: 30 * s, weight: .bold, design: .rounded))
                    Text(standing ? "นั่งครบ \(sit.durationMinutes) นาทีแล้ว ยืดเส้นยืดสายกันหน่อย"
                                  : "พักมาแล้ว \(Fmt.mmss(sit.breakElapsed))")
                        .font(.system(size: 14 * s, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.secondary)
                        .monospacedDigit()
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 10 * s) {
                ForEach(Array(sit.checklistItems.enumerated()), id: \.offset) { i, title in
                    if !title.trimmingCharacters(in: .whitespaces).isEmpty {
                        ChecklistChip(title: title, done: sit.isChecked(i),
                                      theme: theme, scale: s) { sit.toggleCheck(i) }
                    }
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 10 * s) {
                if standing, sit.rules.repeatMinutes > 0 {
                    Text("เตือนอีกครั้งใน \(Fmt.mmss(sit.nextAlertIn))")
                        .font(.system(size: 12 * s, design: .rounded))
                        .foregroundStyle(theme.secondary)
                        .monospacedDigit()
                }
                Spacer(minLength: 0)
                if standing {
                    Button("รับทราบ ✋") { sit.acknowledge() }
                        .buttonStyle(PillButtonStyle(filled: false, color: theme.alert, theme: theme, scale: s))
                }
                Button { sit.backToSeat() } label: {
                    HStack(spacing: 8 * s) {
                        Text("กลับมานั่งแล้ว")
                        if sit.hotKeyEnabled { Text("⌃⌥S").opacity(0.55) }
                    }
                }
                .buttonStyle(PillButtonStyle(filled: true, color: theme.alert, theme: theme, scale: s))
            }
        }
        .padding(22 * s)
        .frame(maxWidth: 600 * s)
        .background(card(s))
    }

    private func card(_ s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
            .fill(theme.faint)
            .overlay(RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                .strokeBorder(theme.text.opacity(0.09), lineWidth: 1))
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
        .background(Capsule().fill(theme.isDark ? Color.black.opacity(0.35) : Color.white.opacity(0.65)))
        .overlay(Capsule().strokeBorder(theme.text.opacity(0.1), lineWidth: 1))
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

    /// ปุ่มไปห้อง พร้อมจำนวนเหรียญ
    private func roomButton(_ s: CGFloat) -> some View {
        Button { openWindow(id: "room") } label: {
            HStack(spacing: 5 * s) {
                Image(systemName: "house.fill")
                Text("\(sit.room.coins)").monospacedDigit()
                Text("🪙").font(.system(size: 11 * s))
                if let r = sit.lastReward, sit.now.timeIntervalSince(r.at) < 6 {
                    Text("+\(r.amount)").foregroundStyle(.green)
                }
            }
            .font(.system(size: 13 * s, weight: .semibold, design: .rounded))
            .padding(.horizontal, 12 * s)
            .frame(height: 34 * s)
            .background(Capsule().fill(theme.isDark ? Color.black.opacity(0.3) : Color.white.opacity(0.6)))
            .overlay(Capsule().strokeBorder(theme.text.opacity(0.1), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .foregroundStyle(theme.text)
        .help("ห้องของฉัน (⌘E)")
    }

    private func settingsButton(_ s: CGFloat) -> some View {
        Button { openSettings() } label: {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 15 * s, weight: .medium))
                .frame(width: 34 * s, height: 34 * s)
                .background(Circle().fill(theme.isDark ? Color.black.opacity(0.3) : Color.white.opacity(0.6)))
                .overlay(Circle().strokeBorder(theme.text.opacity(0.1), lineWidth: 1))
                .contentShape(Circle())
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

/// สถานะชั่วคราวของหน้าจอ (เมาส์ชี้อยู่ไหม, เปิดหน้าตั้งค่าอยู่ไหม)
final class ClockUIState: ObservableObject {
    @Published var hovering = false
    @Published var lastMove = Date.distantPast
}
