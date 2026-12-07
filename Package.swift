// swift-tools-version:5.9
//
// The Swift package published on GitHub: the binary built by build_sdk.sh, downloaded from the
// GitHub release, and KalapaAdsSDK.bundle (nibs, privacy manifest), which a binary target cannot carry.
// build_sdk.sh writes the version and the checksum.

import PackageDescription

let version = "0.2.0"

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
            checksum: "0f2fe357832e6a61fa5d19e6fb17882ef54f09742c135446f4d9416c7c4c4783"
        ),
        .target(
            name: "KalapaAdsSDKResources",
            dependencies: ["KalapaAdsSDK"],
            path: "Sources/KalapaAdsSDKResources",
            resources: [.copy("KalapaAdsSDK.bundle")],
            linkerSettings: [
                .linkedFramework("UIKit"),
                .linkedFramework("WebKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("Combine"),
            ]
        ),
    ]
)
