// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FolikTextCore",
    platforms: [.macOS(.v14), .iOS(.v18)],
    products: [.library(name: "FolikTextCore", targets: ["FolikTextCore"])],
    targets: [.target(name: "FolikTextCore"), .testTarget(name: "FolikTextCoreTests", dependencies: ["FolikTextCore"])]
)
