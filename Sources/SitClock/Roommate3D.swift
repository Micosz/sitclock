// Roommate3D — "ใบเตย" เพื่อนร่วมห้องแบบ 3D (SceneKit)
// ตัวเริ่มต้นประกอบจากรูปทรงพื้นฐานในโค้ด: นักศึกษามหาลัย ฮู้ดตัวโคร่ง กางเกงวอร์ม รองเท้าใส่ในบ้านรูปกระต่าย แว่นกลม
// ถ้าวางไฟล์โมเดลของตัวเองไว้ (.usdz .scn .dae .obj) จะใช้ไฟล์นั้นแทน ดู docs/roommate-model-prompt.md

import SwiftUI
import SceneKit
import SitCore

/// ไฟล์โมเดลของผู้ใช้ เก็บที่ ~/Library/Application Support/SitClock/roommate.<นามสกุล>
enum RoommateModel {
    static let extensions = ["usdz", "usdc", "usda", "scn", "dae", "obj"]

    static var folder: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SitClock", isDirectory: true)
    }

    static var customFile: URL? {
        extensions.map { folder.appendingPathComponent("roommate.\($0)") }
            .first { FileManager.default.fileExists(atPath: $0.path) }
    }

    static func install(from src: URL) throws {
        let ext = src.pathExtension.lowercased()
        guard extensions.contains(ext) else { throw CocoaError(.fileReadUnsupportedScheme) }
        // ลองโหลดก่อน ถ้าเปิดไม่ได้ก็ไม่คัดลอก
        _ = try SCNScene(url: src, options: nil)
        removeCustom()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: src, to: folder.appendingPathComponent("roommate.\(ext)"))
    }

    static func removeCustom() {
        for ext in extensions { try? FileManager.default.removeItem(at: folder.appendingPathComponent("roommate.\(ext)")) }
    }
}

/// ฉาก + โครงตัวละคร + ท่าทางตามสถานะการนั่ง
final class RoommateStage {
    let scene = SCNScene()
    private let root = SCNNode()        // ทั้งตัว (ส่ายตัว กระโดด)
    private let upper = SCNNode()       // ตัวท่อนบน (เอียงซ้ายขวาตอนยืดเส้น)
    private let head = SCNNode()
    private let eyes = SCNNode()        // บีบแนวตั้ง = กะพริบตา / หลับตา
    private let leftArm = SCNNode()
    private let rightArm = SCNNode()
    private(set) var isCustom = false
    private var phase: SitPhase?

    init() {
        scene.background.contents = NSColor.clear
        scene.rootNode.addChildNode(root)
        if let url = RoommateModel.customFile, let custom = try? SCNScene(url: url, options: nil) {
            isCustom = true
            loadCustom(custom)
        } else {
            buildBaitoey()
        }
        addCameraAndLights()
    }

    // MARK: ท่าทาง

    func apply(_ newPhase: SitPhase, animated: Bool = true) {
        guard newPhase != phase else { return }
        phase = newPhase
        for n in [root, upper, head, eyes, leftArm, rightArm] { n.removeAllActions() }

        if !animated {
            pose(newPhase)
            return
        }

        // ส่ายตัวเบาๆ ตลอด
        root.runAction(.repeatForever(.sequence([
            ease(.rotateTo(x: 0, y: 0.14, z: 0, duration: 2.6, usesShortestUnitArc: true)),
            ease(.rotateTo(x: 0, y: -0.14, z: 0, duration: 2.6, usesShortestUnitArc: true)),
        ])))
        guard !isCustom else {
            if newPhase == .standUp { root.runAction(.repeatForever(hop(0.12))) }
            return
        }

        switch newPhase {
        case .sitting:
            rest()
            blink()
            head.runAction(.repeatForever(.sequence([
                .wait(duration: 4), ease(.rotateTo(x: 0, y: 0, z: 0.14, duration: 0.6)),
                .wait(duration: 1.6), ease(.rotateTo(x: 0, y: 0, z: 0, duration: 0.6)),
                .wait(duration: 3), ease(.rotateTo(x: -0.12, y: 0.25, z: 0, duration: 0.7)),
                .wait(duration: 1.2), ease(.rotateTo(x: 0, y: 0, z: 0, duration: 0.7)),
            ])))
        case .standUp:
            blink()
            leftArm.runAction(ease(.rotateTo(x: 0, y: 0, z: -0.15, duration: 0.3)))
            rightArm.runAction(.sequence([
                ease(.rotateTo(x: 0, y: 0, z: 2.6, duration: 0.35)),
                .repeatForever(.sequence([
                    ease(.rotateTo(x: 0, y: 0, z: 2.2, duration: 0.22)),
                    ease(.rotateTo(x: 0, y: 0, z: 2.9, duration: 0.22)),
                ])),
            ]))
            root.runAction(.repeatForever(.sequence([hop(0.12), .wait(duration: 0.5)])))
        case .onBreak:
            blink()
            leftArm.runAction(ease(.rotateTo(x: 0, y: 0, z: -2.85, duration: 0.6)))
            rightArm.runAction(ease(.rotateTo(x: 0, y: 0, z: 2.85, duration: 0.6)))
            upper.runAction(.repeatForever(.sequence([
                ease(.rotateTo(x: 0, y: 0, z: 0.16, duration: 1.4)),
                ease(.rotateTo(x: 0, y: 0, z: -0.16, duration: 1.4)),
            ])))
        case .paused:
            rest()
            eyes.runAction(.scale(to: 1, duration: 0))
            eyes.runAction(.customAction(duration: 0.4) { node, _ in node.scale = SCNVector3(1, 0.08, 1) })
            head.runAction(ease(.rotateTo(x: 0.28, y: 0, z: 0.1, duration: 1.2)))
            head.runAction(.repeatForever(.sequence([
                ease(.moveBy(x: 0, y: -0.02, z: 0, duration: 1.8)), ease(.moveBy(x: 0, y: 0.02, z: 0, duration: 1.8)),
            ])))
        }
    }

    /// ท่านิ่ง (ใช้ตอนเรนเดอร์ภาพพรีวิว)
    private func pose(_ p: SitPhase) {
        root.eulerAngles = SCNVector3(0, 0.12, 0)
        guard !isCustom else { return }
        switch p {
        case .sitting:
            leftArm.eulerAngles = SCNVector3(0, 0, -0.12); rightArm.eulerAngles = SCNVector3(0, 0, 0.12)
            head.eulerAngles = SCNVector3(0, 0, 0.12)
        case .standUp:
            leftArm.eulerAngles = SCNVector3(0, 0, -0.15); rightArm.eulerAngles = SCNVector3(0, 0, 2.6)
            root.position.y = 0.06
        case .onBreak:
            leftArm.eulerAngles = SCNVector3(0, 0, -2.85); rightArm.eulerAngles = SCNVector3(0, 0, 2.85)
            upper.eulerAngles = SCNVector3(0, 0, 0.14)
        case .paused:
            leftArm.eulerAngles = SCNVector3(0, 0, -0.12); rightArm.eulerAngles = SCNVector3(0, 0, 0.12)
            head.eulerAngles = SCNVector3(0.28, 0, 0.1)
            eyes.scale = SCNVector3(1, 0.08, 1)
        }
    }

    private func rest() {
        leftArm.runAction(ease(.rotateTo(x: 0, y: 0, z: -0.12, duration: 0.5)))
        rightArm.runAction(ease(.rotateTo(x: 0, y: 0, z: 0.12, duration: 0.5)))
        upper.runAction(ease(.rotateTo(x: 0, y: 0, z: 0, duration: 0.5)))
        head.runAction(ease(.rotateTo(x: 0, y: 0, z: 0, duration: 0.5)))
    }

    private func blink() {
        eyes.scale = SCNVector3(1, 1, 1)
        eyes.runAction(.repeatForever(.sequence([
            .wait(duration: 3.2, withRange: 2.0),
            .customAction(duration: 0.07) { n, _ in n.scale = SCNVector3(1, 0.1, 1) },
            .wait(duration: 0.08),
            .customAction(duration: 0.07) { n, _ in n.scale = SCNVector3(1, 1, 1) },
        ])))
    }

    private func hop(_ height: CGFloat) -> SCNAction {
        .sequence([ease(.moveBy(x: 0, y: height, z: 0, duration: 0.18)), ease(.moveBy(x: 0, y: -height, z: 0, duration: 0.18))])
    }

    private func ease(_ a: SCNAction) -> SCNAction { a.timingMode = .easeInEaseOut; return a }

    // MARK: ภาพนิ่ง

    func snapshot(size: CGSize) -> NSImage? {
        guard let device = MTLCreateSystemDefaultDevice() else { return nil }
        let r = SCNRenderer(device: device, options: nil)
        r.scene = scene
        r.pointOfView = scene.rootNode.childNode(withName: "camera", recursively: false)
        return r.snapshot(atTime: 0, with: size, antialiasingMode: .multisampling4X)
    }

    // MARK: ตัวละครที่ประกอบในโค้ด

    private func buildBaitoey() {
        let skin = NSColor(calibratedRed: 1.0, green: 0.86, blue: 0.76, alpha: 1)
        let hoodie = NSColor(calibratedRed: 0.73, green: 0.68, blue: 0.93, alpha: 1)      // ม่วงลาเวนเดอร์
        let hoodieDark = NSColor(calibratedRed: 0.62, green: 0.56, blue: 0.85, alpha: 1)
        let pants = NSColor(calibratedRed: 0.55, green: 0.57, blue: 0.62, alpha: 1)       // วอร์มเทา
        let hair = NSColor(calibratedRed: 0.24, green: 0.16, blue: 0.13, alpha: 1)        // น้ำตาลเข้ม
        let slipper = NSColor(calibratedWhite: 0.97, alpha: 1)
        let pink = NSColor(calibratedRed: 1.0, green: 0.62, blue: 0.68, alpha: 1)
        let ink = NSColor(calibratedRed: 0.16, green: 0.12, blue: 0.14, alpha: 1)

        // ขา + รองเท้ากระต่าย
        for side in [-1.0, 1.0] as [CGFloat] {
            root.addChildNode(part(SCNCapsule(capRadius: 0.115, height: 0.62), pants, at: SCNVector3(0.13 * side, 0.4, 0)))
            let shoe = part(SCNSphere(radius: 0.13), slipper, at: SCNVector3(0.14 * side, 0.08, 0.06), scale: SCNVector3(1, 0.62, 1.45))
            root.addChildNode(shoe)
            for ear in [-1.0, 1.0] as [CGFloat] {
                let e = part(SCNCapsule(capRadius: 0.025, height: 0.13), slipper, at: SCNVector3(0.14 * side + 0.035 * ear, 0.18, 0.12))
                e.eulerAngles = SCNVector3(-0.5, 0, 0.25 * ear)
                root.addChildNode(e)
                root.addChildNode(part(SCNSphere(radius: 0.012), pink, at: SCNVector3(0.14 * side + 0.035 * ear, 0.19, 0.145)))
            }
            root.addChildNode(part(SCNSphere(radius: 0.012), ink, at: SCNVector3(0.14 * side, 0.12, 0.24)))
        }

        // ตัวท่อนบนหมุนรอบสะโพก
        upper.position = SCNVector3(0, 0.62, 0)
        root.addChildNode(upper)
        upper.addChildNode(part(SCNCapsule(capRadius: 0.31, height: 0.86), hoodie, at: SCNVector3(0, 0.33, 0), scale: SCNVector3(1.05, 1, 0.82)))
        // ขอบเอวฮู้ด กระเป๋าหน้า เชือกฮู้ด
        upper.addChildNode(part(SCNTorus(ringRadius: 0.29, pipeRadius: 0.045), hoodieDark, at: SCNVector3(0, 0.02, 0), scale: SCNVector3(1.08, 1, 0.84)))
        upper.addChildNode(part(SCNBox(width: 0.32, height: 0.14, length: 0.04, chamferRadius: 0.04), hoodieDark, at: SCNVector3(0, 0.2, 0.245)))
        for s in [-1.0, 1.0] as [CGFloat] {
            upper.addChildNode(part(SCNCylinder(radius: 0.012, height: 0.18), NSColor.white, at: SCNVector3(0.06 * s, 0.54, 0.245)))
        }
        // ฮู้ดที่พับอยู่หลังคอ
        upper.addChildNode(part(SCNTorus(ringRadius: 0.19, pipeRadius: 0.075), hoodieDark, at: SCNVector3(0, 0.7, -0.06), scale: SCNVector3(1.1, 0.7, 1)))

        // แขน หมุนที่หัวไหล่
        for (arm, side) in [(leftArm, -1.0), (rightArm, 1.0)] as [(SCNNode, CGFloat)] {
            arm.position = SCNVector3(0.33 * side, 0.62, 0)
            arm.eulerAngles = SCNVector3(0, 0, 0.12 * side)
            arm.addChildNode(part(SCNCapsule(capRadius: 0.095, height: 0.56), hoodie, at: SCNVector3(0, -0.24, 0)))
            arm.addChildNode(part(SCNTorus(ringRadius: 0.075, pipeRadius: 0.03), hoodieDark, at: SCNVector3(0, -0.48, 0)))
            arm.addChildNode(part(SCNSphere(radius: 0.075), skin, at: SCNVector3(0, -0.55, 0)))
            upper.addChildNode(arm)
        }

        // หัว หมุนที่คอ
        head.position = SCNVector3(0, 0.78, 0)
        upper.addChildNode(head)
        let c = SCNVector3(0, 0.38, 0) // จุดกลางหัว
        head.addChildNode(part(SCNCylinder(radius: 0.08, height: 0.12), skin, at: SCNVector3(0, 0.02, 0)))
        head.addChildNode(part(SCNSphere(radius: 0.4), skin, at: c, scale: SCNVector3(1, 0.95, 0.95)))
        // ผม: ด้านหลัง หน้าม้า มวยผม ปอยข้างแก้ม
        head.addChildNode(part(SCNSphere(radius: 0.425), hair, at: SCNVector3(0, c.y + 0.03, -0.06)))
        head.addChildNode(part(SCNSphere(radius: 0.41), hair, at: SCNVector3(0, c.y + 0.2, 0.05), scale: SCNVector3(1.02, 0.55, 0.92)))
        head.addChildNode(part(SCNSphere(radius: 0.16), hair, at: SCNVector3(0, c.y + 0.4, -0.18)))
        head.addChildNode(part(SCNTorus(ringRadius: 0.1, pipeRadius: 0.03), pink, at: SCNVector3(0, c.y + 0.33, -0.15), euler: SCNVector3(0.6, 0, 0)))
        for s in [-1.0, 1.0] as [CGFloat] {
            head.addChildNode(part(SCNCapsule(capRadius: 0.07, height: 0.42), hair, at: SCNVector3(0.33 * s, c.y - 0.08, 0.06), euler: SCNVector3(0, 0, 0.12 * s)))
        }

        // ตา (บีบแนวตั้งได้) แก้มแดง ปาก
        eyes.position = SCNVector3(0, c.y - 0.03, 0.355)
        head.addChildNode(eyes)
        for s in [-1.0, 1.0] as [CGFloat] {
            eyes.addChildNode(part(SCNSphere(radius: 0.052), ink, at: SCNVector3(0.135 * s, 0, 0), scale: SCNVector3(1, 1.3, 0.5)))
            eyes.addChildNode(part(SCNSphere(radius: 0.016), NSColor.white, at: SCNVector3(0.135 * s + 0.018, 0.025, 0.025)))
            head.addChildNode(part(SCNCylinder(radius: 0.06, height: 0.004), pink.withAlphaComponent(0.75),
                                   at: SCNVector3(0.22 * s, c.y - 0.13, 0.32), euler: SCNVector3(CGFloat.pi / 2, 0, -0.5 * s)))
            // แว่นกลม
            head.addChildNode(part(SCNTorus(ringRadius: 0.085, pipeRadius: 0.009), ink, at: SCNVector3(0.135 * s, c.y - 0.03, 0.39), euler: SCNVector3(CGFloat.pi / 2, 0, 0)))
        }
        head.addChildNode(part(SCNCylinder(radius: 0.006, height: 0.06), ink, at: SCNVector3(0, c.y - 0.02, 0.4), euler: SCNVector3(0, 0, CGFloat.pi / 2)))
        head.addChildNode(part(SCNCapsule(capRadius: 0.013, height: 0.07), NSColor(calibratedRed: 0.75, green: 0.3, blue: 0.35, alpha: 1),
                               at: SCNVector3(0, c.y - 0.17, 0.37), euler: SCNVector3(0, 0, CGFloat.pi / 2)))
    }

    private func part(_ g: SCNGeometry, _ color: NSColor, at p: SCNVector3, scale: SCNVector3? = nil, euler: SCNVector3? = nil) -> SCNNode {
        let m = SCNMaterial()
        m.diffuse.contents = color
        m.lightingModel = .blinn
        m.specular.contents = NSColor(calibratedWhite: 0.12, alpha: 1)
        m.shininess = 0.25
        if color.alphaComponent < 1 { m.transparency = color.alphaComponent; m.blendMode = .alpha }
        g.materials = [m]
        if let s = g as? SCNSphere { s.segmentCount = 40 }
        let n = SCNNode(geometry: g)
        n.position = p
        if let scale { n.scale = scale }
        if let euler { n.eulerAngles = euler }
        return n
    }

    // MARK: โมเดลของผู้ใช้

    private func loadCustom(_ custom: SCNScene) {
        let holder = SCNNode()
        for child in custom.rootNode.childNodes { holder.addChildNode(child) }
        // ย่อ/ขยายให้สูง ~2.1 หน่วย ตั้งเท้าที่พื้น หันหน้าเข้าหากล้อง
        let (mn, mx) = holder.boundingBox
        let height = max(0.001, mx.y - mn.y)
        let s = 2.1 / height
        holder.scale = SCNVector3(s, s, s)
        holder.position = SCNVector3(-(mn.x + mx.x) / 2 * s, -mn.y * s, -(mn.z + mx.z) / 2 * s)
        root.addChildNode(holder)
    }

    private func addCameraAndLights() {
        let cam = SCNCamera()
        cam.fieldOfView = 30
        let camNode = SCNNode()
        camNode.name = "camera"
        camNode.camera = cam
        camNode.position = SCNVector3(0, 1.25, 4.6)
        camNode.look(at: SCNVector3(0, 1.08, 0))
        scene.rootNode.addChildNode(camNode)

        let ambient = SCNLight(); ambient.type = .ambient
        ambient.color = NSColor(calibratedRed: 0.62, green: 0.6, blue: 0.62, alpha: 1)
        let a = SCNNode(); a.light = ambient
        scene.rootNode.addChildNode(a)

        let key = SCNLight(); key.type = .directional
        key.color = NSColor(calibratedRed: 1, green: 0.95, blue: 0.88, alpha: 1)
        key.intensity = 750
        let k = SCNNode(); k.light = key
        k.eulerAngles = SCNVector3(-0.6, 0.5, 0)
        scene.rootNode.addChildNode(k)

        let fill = SCNLight(); fill.type = .directional
        fill.color = NSColor(calibratedRed: 0.75, green: 0.8, blue: 1, alpha: 1)
        fill.intensity = 300
        let f = SCNNode(); f.light = fill
        f.eulerAngles = SCNVector3(-0.2, -0.9, 0)
        scene.rootNode.addChildNode(f)
    }
}

/// SCNView พื้นใสสำหรับวางในห้อง
struct RoommateView: NSViewRepresentable {
    let phase: SitPhase
    /// เปลี่ยนค่านี้เพื่อโหลดโมเดลใหม่ (หลังเลือกไฟล์)
    let modelVersion: Int

    final class Coordinator {
        var stage = RoommateStage()
        var version = 0
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> SCNView {
        let v = SCNView()
        v.backgroundColor = .clear
        v.allowsCameraControl = false
        v.antialiasingMode = .multisampling4X
        v.preferredFramesPerSecond = 30
        v.rendersContinuously = true
        v.isPlaying = true
        v.scene = context.coordinator.stage.scene
        v.pointOfView = v.scene?.rootNode.childNode(withName: "camera", recursively: false)
        context.coordinator.version = modelVersion
        context.coordinator.stage.apply(phase)
        return v
    }

    func updateNSView(_ v: SCNView, context: Context) {
        let c = context.coordinator
        if c.version != modelVersion {
            c.version = modelVersion
            c.stage = RoommateStage()
            v.scene = c.stage.scene
            v.pointOfView = v.scene?.rootNode.childNode(withName: "camera", recursively: false)
        }
        c.stage.apply(phase)
    }
}

// MARK: กล่องคำพูด (พักไว้ ยังไม่โชว์บนหน้าหลัก)

struct SpeechBubble: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 14, weight: .medium, design: .rounded))
            .foregroundStyle(Color(red: 0.2, green: 0.17, blue: 0.22))
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.95))
                    .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
            )
            .overlay(alignment: .bottomLeading) {
                Triangle().fill(Color.white.opacity(0.95)).frame(width: 14, height: 10)
                    .rotationEffect(.degrees(180)).offset(x: 14, y: 9)
            }
            .id(text)
            .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .bottomLeading)))
            .animation(.easeOut(duration: 0.25), value: text)
    }
}

struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}
