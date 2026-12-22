# SitClock

แอปนาฬิกาบน macOS 14+ (SwiftUI) ที่เตือนให้ลุกจากเก้าอี้ รายละเอียดฟีเจอร์และหน้าที่ของแต่ละไฟล์อยู่ใน `README.md`

## คำสั่ง (ต้องรันบน macOS)

- `./scripts/test.sh` เทสต์ SitCore
- `./scripts/build.sh` ได้ `build/SitClock.app`
- `build/SitClock.app/Contents/MacOS/SitClock --render-preview build/previews` ภาพหน้าจอทุกแบบ ไว้ตรวจงาน UI (อย่าชี้ไปที่ `docs` ถ้าไม่ใส่ `--docs`)
- `./scripts/install.sh` ปิดแอปที่เปิดอยู่แล้วติดตั้งทับใน `/Applications`

ถ้าไม่มี Mac ให้เปิด PR: CI (macos-15) รันเทสต์ build และแนบภาพหน้าจอเป็น artifact ชื่อ `previews` (ในภาพจาก CI ปุ่มของระบบจะเป็นป้ายห้ามสีเหลือง ไม่ใช่บั๊ก และอย่าเอาภาพชุดนี้ไปใส่ `docs`)

## กฎ

- กฎและข้อมูลที่ทดสอบได้อยู่ใน `Sources/SitCore` (ห้าม import SwiftUI/AppKit) ส่วน UI และการต่อกับระบบอยู่ใน `Sources/SitClock`
- เทสต์ไม่ใช้ XCTest เพิ่ม `check(...)` ใน `Tests/SitCoreChecks/main.swift`
- ต้อง build ได้ด้วย Command Line Tools อย่างเดียว หน้าจอจึงใช้ `ObservableObject` แทน `@State`
- โค้ดวาดรูปให้ระบุ `Double`/`CGFloat` ให้ชัด compiler ของ CI เข้มกว่าในเครื่อง
- ห้ามเปลี่ยน id ของของแต่งห้อง ผู้ใช้มีเซฟที่อ้างถึงอยู่
- ออกเวอร์ชันใหม่: แก้ `VERSION` และ `CFBundleVersion` ใน `scripts/build.sh`
- ข้อความในแอป คอมเมนต์ และ README เป็นภาษาไทย commit message เป็นภาษาอังกฤษ
