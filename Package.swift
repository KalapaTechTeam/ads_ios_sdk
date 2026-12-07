// swift-tools-version:5.9
//
// The Swift package published on GitHub: the binary built by build_sdk.sh, downloaded from the
// GitHub release, and KalapaAdsSDK.bundle (nibs, privacy manifest), which a binary target cannot carry.
// The privacy manifest is also at the top of the resource target, where Xcode looks for a package's.
// build_sdk.sh writes the version and the checksum.

import PackageDescription

let version = "0.2.1"

let package = Package(
    name: "KalapaAdsSDK",
    platforms: [.iOS("15.1")],
    products: [
        .library(name: "KalapaAdsSDK", targets: ["KalapaAdsSDK", "KalapaAdsSDKResources"]),
    ],
    targets: [
        .binaryTarget(
            name: "KalapaAdsSDK",
            url: "https://github.com/KalapaTechTeam/ads_ios_sdk/releases/download/\(version)/KalapaAdsSDK.xcframework.zip",
            checksum: "f3e2fb431f7b9626b1677582a9737adfb6daec5fb4c9144fce77ce56507a2241"
        ),
        .target(
            name: "KalapaAdsSDKResources",
            dependencies: ["KalapaAdsSDK"],
            path: "Sources/KalapaAdsSDKResources",
            resources: [.copy("KalapaAdsSDK.bundle"), .copy("PrivacyInfo.xcprivacy")],
            linkerSettings: [
                .linkedFramework("UIKit"),
                .linkedFramework("WebKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("Combine"),
            ]
        ),
    ]
)
