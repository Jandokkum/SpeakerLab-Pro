// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SpeakerLabPro",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "SpeakerLabPro", targets: ["SpeakerLabPro"])],
    targets: [.executableTarget(name: "SpeakerLabPro")]
)
