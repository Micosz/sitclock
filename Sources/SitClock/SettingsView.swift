// SettingsView — หน้าตั้งค่า (⌘,) ปรับได้ทุกอย่างจากในแอป
// แท็บ: การนั่ง · เช็กลิสต์ · หน้าตา · ทั่วไป

import SwiftUI
import SitCore

struct SettingsView: View {
    @EnvironmentObject private var sit: SitTimer

    var body: some View {
        TabView {
            SittingSettings().tabItem { Label("การนั่ง", systemImage: "chair.fill") }
            ChecklistSettings().tabItem { Label("เช็กลิสต์", systemImage: "checklist") }
            AppearanceSettings().tabItem { Label("หน้าตา", systemImage: "paintpalette") }
            GeneralSettings().tabItem { Label("ทั่วไป", systemImage: "gearshape") }
        }
        .environmentObject(sit)
        .frame(width: 480, height: 560)
        .onAppear { NSApp.activate(ignoringOtherApps: true) }   // เปิดจากเมนูบน menu bar แล้วให้ขึ้นหน้าสุด
    }
}

// MARK: การนั่ง

private struct SittingSettings: View {
    @EnvironmentObject private var sit: SitTimer

    private static let repeatOptions = [0, 1, 2, 3, 5, 10, 15, 30]
    private static let awayOptions = [1, 2, 3, 5, 10, 15, 30, 60]

    var body: some View {
        Form {
            Section {
                Stepper(value: $sit.rules.sitMinutes, in: SitRules.sitRange, step: 5) {
                    LabeledContent("นั่งรอบละ") {
                        Text("\(sit.rules.sitMinutes) นาที").monospacedDigit().fontWeight(.semibold)
                    }
                }
                HStack(spacing: 6) {
                    Text("ปุ่มลัด").foregroundStyle(.secondary)
                    Spacer()
                    ForEach(SitConfig.durationPresets, id: \.self) { m in
                        Button("\(m)") { sit.rules.sitMinutes = m }
                            .buttonStyle(.bordered)
                            .tint(sit.rules.sitMinutes == m ? .accentColor : nil)
                    }
                }
                .controlSize(.small)
            } footer: {
                Text("เปลี่ยนระหว่างนั่งอยู่ จะเริ่มนับรอบใหม่ทันที")
            }

            Section {
                Picker("เตือนซ้ำทุก", selection: $sit.rules.repeatMinutes) {
                    ForEach(Self.repeatOptions, id: \.self) { m in
                        Text(m == 0 ? "ไม่เตือนซ้ำ" : "\(m) นาที").tag(m)
                    }
                }
                Toggle("มีเสียงตอนเตือน", isOn: $sit.alertSound)
                HStack {
                    Spacer()
                    Button("ลองส่งการแจ้งเตือน") { sit.testAlert() }
                }
            } header: {
                Text("การเตือน")
            }

            Section {
                Picker("ถ้าหายไปเกิน", selection: $sit.rules.awayMinutes) {
                    ForEach(Self.awayOptions, id: \.self) { Text("\($0) นาที").tag($0) }
                }
            } header: {
                Text("ล็อกจอ / จอดับ / sleep")
            } footer: {
                Text("หายไปนานเกินนี้ นับว่าลุกไปแล้ว แล้วเริ่มรอบใหม่ให้เอง")
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: เช็กลิสต์

private struct ChecklistSettings: View {
    @EnvironmentObject private var sit: SitTimer

    var body: some View {
        Form {
            Section {
                ForEach(sit.checklistItems.indices, id: \.self) { i in
                    HStack {
                        Image(systemName: "circle").foregroundStyle(.secondary)
                        TextField("", text: item(i), prompt: Text("รายการที่ \(i + 1)"))
                            .labelsHidden()
                            .textFieldStyle(.plain)
                            .multilineTextAlignment(.leading)
                        Button {
                            sit.checklistItems.remove(at: i)
                        } label: {
                            Image(systemName: "minus.circle.fill").foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help("ลบรายการนี้")
                    }
                }
                if sit.checklistItems.count < SitConfig.maxChecklistItems {
                    Button {
                        sit.checklistItems.append("")
                    } label: {
                        Label("เพิ่มรายการ", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.accentColor)
                }
            } header: {
                Text("สิ่งที่ทำตอนลุก")
            } footer: {
                Text("แสดงเป็นปุ่มให้ติ๊กตอนพัก และใช้เป็นข้อความในการแจ้งเตือน (สูงสุด \(SitConfig.maxChecklistItems) รายการ)")
            }

            Section {
                LabeledContent("ข้อความแจ้งเตือน") {
                    Text(SitConfig.alertMessage(checklist: sit.checklistItems))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }
                HStack {
                    Spacer()
                    Button("ใช้รายการเริ่มต้น") { sit.checklistItems = SitConfig.defaultChecklist }
                }
            }
        }
        .formStyle(.grouped)
    }

    /// binding ที่ไม่พังถ้าแถวถูกลบระหว่างพิมพ์
    private func item(_ i: Int) -> Binding<String> {
        Binding(
            get: { i < sit.checklistItems.count ? sit.checklistItems[i] : "" },
            set: { if i < sit.checklistItems.count { sit.checklistItems[i] = $0 } }
        )
    }
}

// MARK: หน้าตา

private struct AppearanceSettings: View {
    @EnvironmentObject private var sit: SitTimer
    @AppStorage(Pref.theme) private var themeID = Theme.countryID
    @AppStorage(Pref.clockStyle) private var styleID = ClockStyle.minimal.id
    @AppStorage(Pref.petEnabled) private var petEnabled = false
    @AppStorage(Pref.pet) private var petID = Pet.cat.id
    @AppStorage(Pref.showSeconds) private var showSeconds = true
    @AppStorage(Pref.use24h) private var use24h = true
    @AppStorage(Pref.alwaysOnTop) private var alwaysOnTop = false

    private var theme: Theme { Theme.card(themeID, country: sit.room.country) }

    var body: some View {
        Form {
            Section("สไตล์นาฬิกา") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(ClockStyle.all) { st in
                        Button { styleID = st.id } label: { StyleTile(style: st, theme: theme, selected: styleID == st.id) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }

            Section {
                Toggle("แสดงสัตว์เลี้ยงบนนาฬิกา", isOn: $petEnabled)
                if petEnabled {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                        ForEach(Pet.all) { p in
                            Button { petID = p.id } label: {
                                VStack(spacing: 4) {
                                    PetFigure(pet: p, size: 28).frame(height: 36)
                                    Text(p.name).font(.caption2)
                                        .foregroundStyle(petID == p.id ? .primary : .secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(petID == p.id ? Color.accentColor : Color.secondary.opacity(0.25),
                                                  lineWidth: petID == p.id ? 2.5 : 1))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            } header: {
                Text("สัตว์เลี้ยง")
            } footer: {
                Text("เดินเล่นตอนนั่ง หลับตอนหยุดชั่วคราว และกระโดดเรียกเมื่อถึงเวลาลุก")
            }

            Section {
                ForEach(Continent.allCases, id: \.self) { continent in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(continent.title).font(.caption).foregroundStyle(.secondary)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                            ForEach(CountryCatalog.countries(in: continent)) { c in countryButton(c) }
                        }
                    }
                }
            } header: {
                Text("ประเทศ (วิวนอกหน้าต่าง)")
            } footer: {
                Text("เลือกได้ฟรีทุกประเทศ ได้ผนัง พื้น ม่าน และของประจำชาติ 1 ชิ้น แต่งทับเองได้ในโหมดแต่งห้อง (⌘E)")
            }

            Section("สีการ์ดนาฬิกา") { cardGrid }

            Section("นาฬิกา") {
                Toggle("แสดงวินาที", isOn: $showSeconds)
                Toggle("แบบ 24 ชั่วโมง", isOn: $use24h)
                Toggle("ลอยอยู่เหนือหน้าต่างอื่น", isOn: $alwaysOnTop)
            }
        }
        .formStyle(.grouped)
    }

    private func countryButton(_ c: Country) -> some View {
        let selected = sit.room.country == c
        return Button { sit.chooseCountry(c.id) } label: {
            HStack(spacing: 6) {
                Text(c.flag)
                Text(c.name).font(.caption).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(selected ? Color.accentColor : Color.secondary.opacity(0.25), lineWidth: selected ? 2.5 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var cardGrid: some View {
        let options = [Theme.forCountry(sit.room.country)] + Theme.basics
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 12) {
            ForEach(options) { t in
                let selected = Theme.card(themeID, country: sit.room.country).id == t.id
                Button { themeID = t.id } label: {
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(LinearGradient(colors: t.background, startPoint: .topLeading, endPoint: .bottomTrailing))
                            .overlay(Circle().fill(t.accent).frame(width: 10, height: 10))
                            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .strokeBorder(selected ? Color.accentColor : Color.secondary.opacity(0.3), lineWidth: selected ? 2.5 : 1))
                            .frame(height: 38)
                        Text(t.id == Theme.countryID ? "ตามประเทศ" : t.name).font(.caption)
                            .foregroundStyle(selected ? .primary : .secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }
}

/// ตัวอย่างสไตล์นาฬิกาบนพื้นหลังที่เลือกอยู่
private struct StyleTile: View {
    let style: ClockStyle
    let theme: Theme
    let selected: Bool

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(LinearGradient(colors: theme.background, startPoint: .topLeading, endPoint: .bottomTrailing))
                Text("12:34")
                    .font(.system(size: 26 * style.size, weight: style.weight, design: style.design))
                    .monospacedDigit()
                    .foregroundStyle(style.fill(theme: theme, status: theme.accent))
                    .shadow(color: style.glow ? theme.accent.opacity(0.8) : .clear, radius: 6)
            }
            .frame(height: 58)
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(selected ? Color.accentColor : Color.secondary.opacity(0.3), lineWidth: selected ? 2.5 : 1))
            Text(style.name).font(.caption)
                .foregroundStyle(selected ? .primary : .secondary)
        }
        .contentShape(Rectangle())
    }
}

// MARK: ทั่วไป

private struct GeneralSettings: View {
    @EnvironmentObject private var sit: SitTimer

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    }

    var body: some View {
        Form {
            Section {
                Toggle("เปิด SitClock เองตอน login", isOn: $sit.launchAtLogin)
            } footer: {
                Text("มีผลตั้งแต่ login ครั้งหน้า")
            }

            Section {
                Toggle("คีย์ลัด ⌃⌥S = กลับมานั่งแล้ว (กดได้จากทุกแอป)", isOn: $sit.hotKeyEnabled)
            } header: {
                Text("คีย์ลัด")
            } footer: {
                Text("ในแอป: ⌘L ลุกเลย · ⌘P พัก/ทำต่อ · ⌘R รีเซ็ต · ⌘, ตั้งค่า")
            }

            Section {
                HStack {
                    Text("SitClock \(version)").foregroundStyle(.secondary)
                    Spacer()
                    Button("คืนค่าเริ่มต้น") { sit.restoreDefaults() }
                }
            } footer: {
                Text("คืนค่าเวลานั่ง การเตือน และเช็กลิสต์ เป็นค่าเริ่มต้น")
            }
        }
        .formStyle(.grouped)
    }
}
