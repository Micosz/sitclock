// swift-tools-version:5.9
// เปิดโปรเจกต์นี้ใน Xcode ได้ด้วย: open Package.swift
import PackageDescription

let package = Package(
    name: "SitClock",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "SitClock", path: "Sources/SitClock")
    ]
)
