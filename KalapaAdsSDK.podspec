# The podspec on the public GitHub repo, which apps point to with `:podspec` (CocoaPods trunk takes no
# new versions): the binary built by build_sdk.sh, downloaded from the GitHub release.
# ../KalapaAdsSDK.podspec builds from source and stays internal.
# build_sdk.sh writes the version and the checksum.

Pod::Spec.new do |s|
  s.name             = 'KalapaAdsSDK'
  s.version          = '0.2.1'
  s.summary          = 'Kalapa Ads SDK for iOS: banner, interstitial and native ads.'
  s.description      = <<-DESC
    Kalapa Ads SDK serves Kalapa Ads Network creatives in iOS apps: native ads for UIKit and
    SwiftUI, the mini-app they open, and the banner and interstitial formats.
  DESC

  s.homepage         = 'https://github.com/KalapaTechTeam/ads_ios_sdk'
  s.license          = { :type => 'Commercial', :text => 'Copyright Kalapa. All rights reserved.' }
  s.author           = { 'Kalapa' => 'dev@kalapa.vn' }
  s.source           = {
    :http => "https://github.com/KalapaTechTeam/ads_ios_sdk/releases/download/#{s.version}/KalapaAdsSDK.xcframework.zip",
    :sha256 => 'f3e2fb431f7b9626b1677582a9737adfb6daec5fb4c9144fce77ce56507a2241'
  }

  s.ios.deployment_target = '15.1'
  s.swift_version    = '5.9'
  s.static_framework = true

  s.vendored_frameworks = 'KalapaAdsSDK.xcframework'
  s.resources        = 'KalapaAdsSDK.bundle'
  s.frameworks       = 'UIKit', 'WebKit', 'SwiftUI', 'Combine'
end
