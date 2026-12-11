<p align="center">
  <img src="docs/icon.png" width="128" alt="SitClock icon">
</p>

<h1 align="center">SitClock</h1>

<p align="center">
  นาฬิกาตั้งโต๊ะบน Mac ที่คอยเตือนให้ลุกจากเก้าอี้<br>
  <sub>A desk clock for macOS that reminds you to stand up and move.</sub>
</p>

<p align="center">
  <img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-111?logo=apple">
  <img alt="Swift" src="https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white">
  <img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-5EEAD4">
</p>

<p align="center">
  <img src="docs/sitting-midnight.png" width="760" alt="SitClock">
</p>

เปิดทิ้งไว้ข้างจอเป็นนาฬิกาตัวใหญ่ ใต้นาฬิกามีหลอดบอกว่านั่งมานานแค่ไหนแล้ว พอครบเวลา หน้าจอจะเปลี่ยนเป็นสีอุ่น พร้อมส่ง notification ให้ลุกไปยืดเส้นยืดสาย

## ฟีเจอร์

- 🕰 **นาฬิกาตัวใหญ่** อ่านง่ายจากระยะไกล ย่อขยายหน้าต่างหรือเปิดเต็มจอได้ ทุกอย่างปรับขนาดตามหน้าต่าง
- 🪑 **นับเวลานั่ง** รอบละ 5–120 นาที (ค่าเริ่มต้น 40) หลอดเวลาเปลี่ยนสีเมื่อใกล้ครบ
- 🙋 **ลุกเองได้ก่อนครบเวลา** กด **ลุกเลย** แล้วเข้าช่วงพักทันที
- 🚶 **เตือนให้ลุก** ด้วย notification พร้อมเสียง และเตือนซ้ำจนกว่าจะกดรับทราบ (ค่าเริ่มต้นทุก 5 นาที)
- ✅ **เช็กลิสต์ตอนพัก** แก้รายการเองได้ ค่าเริ่มต้น: ยืดตัว · บีบสะบัก 10 ครั้ง · เดิน 3–5 นาที
- ⌨️ **คีย์ลัด ⌃⌥S** กด "กลับมานั่งแล้ว" ได้จากทุกแอป ไม่ต้องขอสิทธิ์ Accessibility
- 💤 **รู้ว่าลุกไปแล้วจริง** ถ้า Mac sleep, จอดับ หรือล็อกจอนานเกินที่ตั้งไว้ (ค่าเริ่มต้น 5 นาที) จะนับเป็นการลุกหนึ่งครั้งและเริ่มรอบใหม่ให้เอง
- ⚙️ **ตั้งค่าได้ทุกอย่างในแอป** (⌘,) เวลานั่ง, รอบเตือนซ้ำ, เสียง, เกณฑ์หายไป, เช็กลิสต์, ธีม, คีย์ลัด, เปิดเองตอน login
- 📊 **สถิติวันนี้** ลุกไปกี่ครั้ง นั่งรวมกี่ชั่วโมง
- 🎨 **เลือกสไตล์นาฬิกากับพื้นหลังแยกกัน**: นาฬิกา 6 แบบ (มินิมอล · ตัวหนา · คลาสสิก · ดิจิทัล · นีออน · ไล่สี) พื้นหลัง 8 แบบ และธีมประเทศ 🇹🇭 🇯🇵 🇰🇷 🇫🇷
- 🏠 **ห้องของฉัน (เกมแต่งห้อง)** ลุกตามเวลาแล้วได้เหรียญ เอาไปซื้อห้องใหม่ที่วิวนอกหน้าต่างไม่เหมือนกัน 12 ที่ (เมือง ทุ่งนา เจ้าพระยา ทะเล ดอย ป่าฝน หิมะ โตเกียว ทะเลทราย แสงเหนือ ใต้ทะเล อวกาศ) ท้องฟ้าเปลี่ยนตามเวลาจริง และมีของแต่งอีกกว่า 60 ชิ้น
- 🧑‍🎓 **ใบเตย เพื่อนร่วมห้อง 3D** ขยับตามสถานะ: โบกมือเรียกตอนถึงเวลาลุก ยืดเส้นตอนพัก สัปหงกตอนหยุด และพูดเรื่อยเปื่อยเป็นพันประโยค ใช้โมเดล 3D ของตัวเองได้ ([คู่มือ prompt](docs/roommate-model-prompt.md))
- 🐈 **สัตว์เลี้ยงบนนาฬิกา** (เปิดได้ในตั้งค่า) เดินเล่นตอนนั่ง หลับตอนพัก กระโดดเรียกเมื่อถึงเวลาลุก มีแมว หมา กระต่าย เพนกวิน แฮมสเตอร์ และส้มจี๊ด
- 📌 **ลอยเหนือหน้าต่างอื่นได้** และมีตัวนับบน menu bar ปิดหน้าต่างไปแล้วก็ยังเตือนอยู่

## หน้าตา

| ถึงเวลาลุก | กำลังพัก |
|---|---|
| ![Stand up](docs/standup-midnight.png) | ![On break](docs/break-dusk.png) |
| **Paper** (ใกล้ครบเวลา) | **Forest** |
| ![Paper](docs/sitting-paper.png) | ![Forest](docs/sitting-forest.png) |

**ห้องของฉัน**

| ห้องแรก (คอนโดเปล่า + ร้านค้า) | ริมทะเล: ใบเตยเรียกให้ลุก |
|---|---|
| ![Start](docs/room-start.png) | ![Beach](docs/room-beach.png) |
| **โตเกียวตอนเย็น: ยืดเส้นตอนพัก** | **แสงเหนือ: สัปหงกตอนหยุด** |
| ![Tokyo](docs/room-tokyo.png) | ![Aurora](docs/room-aurora.png) |

ได้เหรียญจาก: ลุก 1 ครั้ง = 10 🪙 · ติ๊กเช็กลิสต์ครบ +5 · นั่งทุก 10 นาที +1

**สไตล์นาฬิกา**

| นีออน · Ocean | ดิจิทัล · Graphite | คลาสสิก · Sakura |
|---|---|---|
| ![Neon](docs/style-neon-ocean.png) | ![Digital](docs/style-digital-graphite.png) | ![Classic](docs/style-classic-sakura.png) |
| **ตัวหนา · Mono** | **ไล่สี · Dusk** | |
| ![Bold](docs/style-bold-mono.png) | ![Gradient](docs/style-gradient-dusk.png) | |

**ธีมประเทศ + สัตว์เลี้ยง**

| 🇹🇭 ไทย | 🇯🇵 ญี่ปุ่น | 🇰🇷 เกาหลี | 🇫🇷 ฝรั่งเศส |
|---|---|---|---|
| ![Thailand](docs/country-thailand.png) | ![Japan](docs/country-japan.png) | ![Korea](docs/country-korea.png) | ![France](docs/country-france.png) |

## ติดตั้ง

ต้องมี macOS 14 ขึ้นไป และ Xcode Command Line Tools (ไม่ต้องลง Xcode ตัวเต็ม)

```bash
xcode-select --install          # ข้ามได้ถ้ามีแล้ว
git clone https://github.com/Micosz/sitclock.git
cd sitclock
./scripts/install.sh
```

สคริปต์จะ build แอปไปไว้ที่ `/Applications/SitClock.app` และตั้งให้เปิดเองทุกครั้งที่ login ครั้งแรก macOS จะถามเรื่อง notification ให้กด **Allow**

> ถ้าแค่อยากลองโดยไม่ติดตั้ง: `./scripts/build.sh && open build/SitClock.app`

### ถอนการติดตั้ง / ปิดการเปิดอัตโนมัติ

```bash
./scripts/uninstall.sh
```

ถ้าแค่ไม่อยากให้เปิดตอน login แต่ยังเก็บแอปไว้:

```bash
launchctl bootout gui/$(id -u)/io.github.micosz.sitclock
rm ~/Library/LaunchAgents/io.github.micosz.sitclock.plist
```

## วิธีใช้

ขยับเมาส์บนหน้าต่าง แถบปุ่มจะโผล่ขึ้นมาด้านล่าง แล้วหายไปเองเมื่อเลิกขยับ

| ปุ่ม / คีย์ | ทำอะไร |
|---|---|
| 🚶 · **⌘L** | ลุกเลย พักตอนนี้โดยไม่ต้องรอครบเวลา |
| 🪑 · **⌃⌥S** | กลับมานั่งแล้ว เริ่มนับรอบใหม่ (กดได้จากทุกแอป) |
| ⏸ · **⌘P** | พักชั่วคราว / ทำต่อ |
| ↺ · **⌘R** | รีเซ็ตเป็นเวลาเต็มแล้วหยุดรอไว้ |
| 📌 | ลอยอยู่เหนือหน้าต่างอื่น |
| ⤢ | เต็มจอ |
| 🏠 · **⌘E** | เปิดห้องของฉัน (ปุ่ม 🏠 มุมขวาบนบอกจำนวนเหรียญด้วย) |
| ⚙︎ · **⌘,** | เปิดหน้าตั้งค่า |

ตอนถึงเวลาลุก กด **รับทราบ ✋** เพื่อหยุดเตือนซ้ำและเริ่มนับเวลาพัก กลับมาแล้วกด **กลับมานั่งแล้ว** (หรือ ⌃⌥S) ปุ่มทั้งสองกดได้จาก notification ด้วย

## โครงสร้างโปรเจกต์

```
Sources/SitCore/         กฎล้วนๆ ไม่แตะระบบ ทดสอบได้
  SitSession.swift       สถานะนั่ง/พัก/เตือน: รับ SitEvent → คืน SitEffect
  DailyStats.swift       สถิติรายวัน (ลุกกี่ครั้ง นั่งรวมเท่าไร)
  SitConfig.swift        ค่าคงที่ และตัวจัดรูปแบบเวลา
  Room.swift             ของในร้าน เหรียญ ของที่มี/ที่วาง กติกาการให้เหรียญ
  Chatter.swift          สุ่มประโยคของใบเตยตามสถานะ เวลา และวิว
  ChatterBank.swift      คลังประโยค
Sources/SitClock/
  SitClockApp.swift      จุดเริ่มแอป, หน้าต่าง, เมนูบน menu bar
  SitTimer.swift         ต่อสาย SitSession เข้ากับระบบจริง
  SystemAdapters.swift   ตรวจจับ sleep/ล็อกจอ, notification, คีย์ลัด ⌃⌥S
  SettingsView.swift     หน้าตั้งค่า (⌘,)
  Prefs.swift            คีย์การตั้งค่า
  ClockView.swift        หน้าจอหลัก
  Components.swift       ปุ่ม, หลอดเวลา, ตัวปรับหน้าต่าง
  Theme.swift            พื้นหลังและธีมประเทศ
  ClockStyle.swift       สไตล์ตัวเลขนาฬิกา
  Pet.swift              สัตว์เลี้ยงบนนาฬิกา
  RoomView.swift         หน้าต่างห้องของฉัน + ร้านค้า
  RoomScene.swift        วาดห้อง ผนัง พื้น ม่าน ของแต่ง
  WindowScene.swift      วิวนอกหน้าต่าง 12 แบบ ตามเวลาจริง
  Roommate3D.swift       ใบเตย (SceneKit) + โหลดโมเดลของผู้ใช้
  PreviewRenderer.swift  เรนเดอร์ภาพหน้าจอใน docs/
Tests/SitCoreChecks/     เทสต์ของ SitCore
scripts/
  build.sh · test.sh · install.sh · uninstall.sh · make_icon.sh
```

รันเทสต์ (ใช้แค่ Command Line Tools ไม่ต้องมี Xcode):

```bash
./scripts/test.sh
```

เปิดใน Xcode ได้ด้วย `open Package.swift` ส่วนภาพหน้าจอใน `docs/` สร้างใหม่ได้ด้วยคำสั่งนี้:

```bash
./scripts/build.sh && build/SitClock.app/Contents/MacOS/SitClock --render-preview docs
```

## License

[MIT](LICENSE)
