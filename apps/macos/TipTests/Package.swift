// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "DiskardTipTests", platforms: [.macOS(.v14)], targets: [
  .testTarget(name: "TipTests", path: "Tests", resources: [.copy("Tips.storekit")])
])
