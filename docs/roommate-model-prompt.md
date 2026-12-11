# สร้างโมเดล 3D ของ "ใบเตย" เอง

แอปมีใบเตยตัวเริ่มต้นให้อยู่แล้ว เป็นตัวที่ประกอบจากรูปทรงพื้นฐานในโค้ด ([`Roommate3D.swift`](../Sources/SitClock/Roommate3D.swift)) ถ้าอยากได้ตัวที่สวยละเอียดกว่านี้ ทำตามคู่มือนี้ แล้วเอาไฟล์มาใส่ในแอปได้เลย

<p align="center"><img src="room-tokyo.png" width="640" alt="ใบเตยในห้อง"></p>

## 1. โปรไฟล์ตัวละคร

| | |
|---|---|
| ชื่อ | ใบเตย |
| อายุ | 20 ปี นักศึกษามหาลัยปี 2 (ผู้ใหญ่) |
| นิสัย | สบายๆ ขี้เล่น ชอบอยู่บ้าน ชอบชานมไข่มุก ห่วงเพื่อน |
| ทรงผม | ยาวประบ่า สีน้ำตาลเข้ม มีหน้าม้า มวยผมด้านหลัง และยางรัดผมสีชมพู |
| ชุด | ฮู้ดตัวโคร่งสีม่วงลาเวนเดอร์ กางเกงวอร์มสีเทา รองเท้าใส่ในบ้านสีขาวรูปกระต่าย |
| ของประจำตัว | แว่นกลมกรอบบาง แก้มแดงนิดๆ |
| สัดส่วน | ชิบิ หัวโต ตัวสูงประมาณ 3 หัว |

## 2. Prompt สำหรับเว็บแปลงข้อความเป็น 3D (Meshy, Tripo, Rodin)

เว็บพวกนี้ใช้ภาษาอังกฤษได้ผลดีที่สุด คัดลอกไปวางได้เลย

**Prompt หลัก**

```text
A cute stylized 3D chibi character of a 20-year-old female university student relaxing at home.
Big head, small body (about 3 heads tall), soft rounded shapes, friendly gentle smile, rosy cheeks,
thin round glasses. Shoulder-length dark brown hair with straight bangs, a small bun at the back
tied with a pink scrunchie. Wearing a loose oversized lavender hoodie with a front pocket and white
drawstrings, comfy grey sweatpants, fluffy white bunny house slippers. Standing in a relaxed A-pose,
facing forward. Clean pastel colors, smooth matte materials, Pixar / Animal Crossing inspired,
game-ready, full body, centered.
```

**Negative prompt** (ถ้าเว็บมีช่องนี้)

```text
realistic, photorealistic, revealing clothes, school uniform, child, horror, extra limbs, extra fingers,
distorted face, text, watermark, background props, base platform
```

**ตั้งค่าที่แนะนำ**
- Art style: Cartoon หรือ Stylized
- Topology: Quad, ประมาณ 20k–30k triangles
- Texture: PBR, 2048 px
- เลือกให้ rig อัตโนมัติ (humanoid) ถ้ามี จะได้ใส่ท่าทางต่อได้

## 3. Prompt ทำภาพอ้างอิงก่อน (สำหรับ image-to-3D)

ถ้าแปลงจากภาพจะได้หน้าตาตรงใจกว่า ให้ใช้ prompt นี้กับเว็บสร้างภาพก่อน แล้วค่อยเอาภาพหน้าตรงไปให้เว็บ 3D

```text
Character turnaround sheet, front view, side view and back view, of a cute chibi 20-year-old female
university student at home: oversized lavender hoodie, grey sweatpants, white bunny slippers, thin
round glasses, shoulder-length dark brown hair with bangs and a small bun with a pink scrunchie.
A-pose, neutral expression with a soft smile, flat pastel colors, clean line art, plain white
background, 3D render style, consistent proportions across views.
```

## 4. ใส่ท่าทาง (ไม่บังคับ)

ถ้าโมเดลมีท่าทางอยู่ในไฟล์ แอปจะเล่นท่าทางนั้นวนไปเรื่อยๆ ถ้าไม่มี แอปจะทำให้ตัวส่ายและกระโดดเบาๆ ให้เอง

1. อัปโหลดโมเดลขึ้น [Mixamo](https://www.mixamo.com) แล้วให้ rig อัตโนมัติ
2. ท่าที่เหมาะ: `Breathing Idle`, `Waving`, `Stretching`, `Sitting Idle`
3. ดาวน์โหลดเป็น FBX แล้วไปทำขั้นต่อไป

## 5. แปลงเป็นไฟล์ที่แอปเปิดได้

แอปเปิดไฟล์ได้ 4 แบบ: `.usdz` (แนะนำ) · `.scn` · `.dae` · `.obj`

- **ได้ไฟล์ .glb / .gltf / .fbx มา:** เปิดใน [Reality Converter](https://developer.apple.com/augmented-reality/tools/) ของ Apple (ฟรี) แล้ว Export เป็น `.usdz`
- **ทำใน Blender:** File → Export → Universal Scene Description แล้วตั้งนามสกุลเป็น `.usdz`
- **ทำตัวละครใน VRoid Studio (.vrm):** ลงส่วนเสริม VRM ใน Blender แล้ว import → export เป็น `.usdz`

ข้อกำหนดของไฟล์:
- แกน Y ชี้ขึ้น หันหน้าไปทางแกน +Z
- สูงเท่าไรก็ได้ แอปย่อขยายให้พอดีและตั้งเท้าที่พื้นให้เอง
- รวมเป็นไฟล์เดียว ฝัง texture ไว้ในไฟล์

## 6. ใส่ในแอป

1. เปิด **ห้องของฉัน** (⌘E หรือปุ่ม 🏠 บนนาฬิกา)
2. กดไอคอนรูปคนที่มุมขวาบน แล้วเลือก **ใช้โมเดล 3D ของฉัน…**
3. เลือกไฟล์ แล้วตัวใหม่จะมาแทนใบเตยทันที (ไฟล์ถูกคัดลอกไปไว้ที่ `~/Library/Application Support/SitClock/`)

ถ้าอยากกลับไปใช้ตัวเดิม กดเมนูเดียวกัน แล้วเลือก **กลับไปใช้ใบเตยแบบเดิม**

## ปรับตัวเริ่มต้นในโค้ด

ถ้าแค่อยากเปลี่ยนสีฮู้ด สีผม หรือถอดแว่น แก้ได้ในฟังก์ชัน `buildBaitoey()` ของ [`Roommate3D.swift`](../Sources/SitClock/Roommate3D.swift) สีอยู่ด้านบนสุดของฟังก์ชัน
