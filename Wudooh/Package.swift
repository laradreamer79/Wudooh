// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WudoohSignMatching",
    targets: [
        .target(name: "SignMatching", path: "Wudooh/Model/SignMatching"),
        .testTarget(name: "SignMatchingTests", dependencies: ["SignMatching"])
    ]
)
