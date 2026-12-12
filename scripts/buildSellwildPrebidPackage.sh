#!/bin/bash
# Builds the Swift package the way apps consume it: a throwaway package that depends on this
# checkout by path, built with xcodebuild for the iOS simulator. (`swift build` plans a macOS
# build, and the OMSDK xcframework has no macOS slice.)
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/Consumer/Sources/Consumer"
cat > "$WORK/Consumer/Package.swift" <<SWIFT
// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "Consumer",
    platforms: [.iOS(.v15)],
    products: [.library(name: "Consumer", targets: ["Consumer"])],
    dependencies: [.package(path: "$REPO")],
    targets: [.target(name: "Consumer", dependencies: [
        .product(name: "SellwildPrebidSDK", package: "sellwild-prebid-mobile-ios"),
        .product(name: "SellwildPrebidGAMEventHandlers", package: "sellwild-prebid-mobile-ios"),
        .product(name: "SellwildPrebidAdMobAdapters", package: "sellwild-prebid-mobile-ios"),
        .product(name: "SellwildPrebidMAXAdapters", package: "sellwild-prebid-mobile-ios"),
    ])]
)
SWIFT
cat > "$WORK/Consumer/Sources/Consumer/Consumer.swift" <<'SWIFT'
import SellwildPrebidSDK
import SellwildPrebidGAMEventHandlers
public func consumerCheck() -> String {
    SellwildPrebid.shared.gzipAuctionRequests = true
    return SellwildPrebid.shared.version
}
SWIFT

cd "$WORK/Consumer"
xcodebuild -scheme Consumer -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$WORK/dd" build -quiet

echo "✅ SPM package build succeeded"
