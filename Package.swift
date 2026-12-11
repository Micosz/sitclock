// swift-tools-version:5.9
// เปิดโปรเจกต์นี้ใน Xcode ได้ด้วย: open Package.swift
import PackageDescription

let package = Package(
    name: "SitClock",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "SitCore", path: "Sources/SitCore"),
        .executableTarget(name: "SitClock", dependencies: ["SitCore"], path: "Sources/SitClock"),
        // เทสต์แบบไม่ใช้ macro (รันได้ด้วย Command Line Tools): ./scripts/test.sh หรือ swift run SitCoreChecks
        .executableTarget(name: "SitCoreChecks", dependencies: ["SitCore"], path: "Tests/SitCoreChecks"),
    ]
)
