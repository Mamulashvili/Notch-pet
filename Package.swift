// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "NotchFriend",
    platforms: [.macOS(.v14)],
    targets: [.executableTarget(name: "NotchFriend", path: "Sources/NotchFriend")]
)
