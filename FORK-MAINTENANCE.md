# SellwildPrebid Fork Maintenance

## Why This Fork Exists

Prebid Mobile SDK uses a **singleton pattern** (`Prebid.shared`) — there's only one global Prebid configuration per app. When a host app (like WeatherBug) uses their own Prebid Mobile SDK for their ads, initializing Sellwild's SDK would **overwrite their Prebid Server URL**, breaking their ad setup.

This fork renames the module, public classes, AND all internal Objective-C symbols/headers/frameworks so Sellwild's Prebid can fully coexist with an unmodified `PrebidMobile` pod in the same app — via both SPM and CocoaPods.

## Fork Location

- **Upstream**: https://github.com/prebid/prebid-mobile-ios
- **Fork**: https://github.com/Antengo/sellwild-prebid-mobile-ios

## What Changed (three layers of renaming)

CocoaPods puts all pods in one Xcode project with header maps keyed by basename and a single link namespace, so surface-level renames aren't enough. Three layers were required:

### 1. Module & public API (`scripts/rename-namespace.sh`)

| Original | Renamed |
|----------|---------|
| Module: `PrebidMobile` | Module: `SellwildPrebidSDK` (⚠️ NOT `SellwildPrebid` — would collide with the class name and make `SellwildPrebid.BannerView` ambiguous) |
| Class: `Prebid` | Class: `SellwildPrebid` |
| Class: `BannerAdUnit` | Class: `SellwildBannerAdUnit` |
| Event handlers | `SellwildPrebidGAMEventHandler`, etc. |

### 2. Internal ObjC symbols & headers (`scripts/rename-pbm-prefix.sh`)

Needed because two pods with identically-named private headers / ObjC classes collide in CocoaPods (header shadowing + duplicate symbols at link time).

- All `PBM*` files and classes → `SWPBM*` (~654 files)
- `@objc(...)` exposed names in `Signals.swift`: `PBApi` → `SWPBApi`, `PBPlacement` → `SWPBPlacement`, etc.
- `OMSDKVersionProvider_Objc` → `SWOMSDKVersionProvider_Objc`
- `InternalUserConsentDataManager` → `SWInternalUserConsentDataManager`
- Colliding header basenames renamed: `Log+Extensions.h` → `SWLog+Extensions.h`, `SwiftImport.h` → `SWSwiftImport.h`, `Prebid+TestExtension.h` → `SellwildPrebid+TestExtension.h`

### 3. Vendored OMSDK framework (`scripts/rename-omsdk-framework.sh`)

- `OMSDK_Prebidorg.xcframework` → `OMSDK_Sellwild.xcframework` (embedded framework names must be unique per app)
- Referenced in both `Package.swift` and `SellwildPrebid.podspec`
- Note: the *classes inside* OMSDK (`OMIDPrebidorg*`) are unchanged (prebuilt binary) — a benign "class implemented in both" runtime warning is expected when coexisting.

## Distribution

### SPM

```swift
.package(url: "https://github.com/Antengo/sellwild-prebid-mobile-ios.git", exact: "1.4.2"),
// product: "SellwildPrebidSDK"
```

### CocoaPods

Podspecs in this repo: `SellwildPrebid`, `SellwildPrebidGAMEventHandlers`, `SellwildPrebidAdMobAdapters`, `SellwildPrebidMAXAdapters`. **Not on the public trunk** — partners use direct git refs:

```ruby
pod 'SellwildPrebid', :git => 'https://github.com/Antengo/sellwild-prebid-mobile-ios.git', :tag => '1.4.2'
pod 'SellwildPrebidGAMEventHandlers', :git => 'https://github.com/Antengo/sellwild-prebid-mobile-ios.git', :tag => '1.4.2'
```

Key podspec settings (do not remove):
- `SellwildPrebid.podspec` sets `module_name = 'SellwildPrebidSDK'` — keeps the CocoaPods module name identical to SPM and avoids the module/class name collision.

## Release Process

Fork versions are independent of SellwildSDK versions and of upstream Prebid versions. 1.4.x was based on upstream 3.3.1; 1.5.0 is based on upstream 3.4.1. 1.5.1 adds two upstream fixes made after 3.4.1: prebid-mobile-ios #1355 (a load in progress finishes after `stopRefresh()`, and the refresh timer is cancelled) and #1484 (`loadAd()` during a load turns refresh back on). At the next true-up, take upstream's version of `BannerView.swift` and `AdLoadFlowController.swift` if it has both. Check `sellwild-sdk`'s `Package.swift` for the fork version each SDK release pins.

1. Bump `s.version` in all 4 podspecs (and the `SellwildPrebid` dependency pin inside the adapter podspecs)
2. Commit, tag (e.g. `1.4.3`), push with `--tags`
3. In `sellwild-sdk`: bump `SellwildSDK.podspec` (version + fork dependency pins), `Package.swift` (`exact:` pin), `AGENTS.md` and `docs-site/guide/ios.md` snippets; commit, tag, push
4. **Never move an existing tag** — cut a new version (partners' CocoaPods/SPM caches pin tag→SHA)

## Verification (required before declaring a release done)

```bash
# SPM path
cd sellwild-sdk/samples/feed-demo-ios
xcodebuild -project FeedDemo.xcodeproj -scheme FeedDemo \
  -destination "platform=iOS Simulator,name=iPhone 15" build

# CocoaPods coexistence path — Podfile with BOTH:
#   pod 'PrebidMobile', '~> 3.0'
#   pod 'SellwildSDK' (+ the two fork pods, via git tags)
pod install && xcodebuild -workspace TestApp.xcworkspace -scheme TestApp \
  -destination "platform=iOS Simulator,name=iPhone 15" build ENABLE_BITCODE=NO
```

Both must build with 0 errors and no duplicate-symbol link failures.

## How to Update the Fork (upstream Prebid bump)

A plain `git merge <upstream-tag>` conflicts on almost every renamed file, and
upstream keeps converting Objective-C files to Swift, so the fork's edits to
those files have nothing to merge into. Re-shade the new upstream instead and
carry the fork's own changes over (this is how 1.5.0 was built from 3.4.1):

```bash
cd sellwild-prebid-mobile-ios
git fetch upstream --tags
OLD_BASE=$(git merge-base master upstream/master)   # upstream commit the fork is based on

# 1. The fork's own changes = master minus the scripted renames of its base
git checkout -b ren-base $OLD_BASE
cp <saved copy of master's scripts/rename-*.sh> scripts/
./scripts/rename-namespace.sh && ./scripts/rename-pbm-prefix.sh
git add -A && git commit -F <msg file>
git diff --binary ren-base master > /tmp/fork-delta.patch

# 2. Rename the new upstream the same way
git checkout -b true-up <upstream-tag>      # cherry-pick any unreleased upstream fixes first
cp <saved copy of master's scripts/rename-*.sh> scripts/
./scripts/rename-namespace.sh && ./scripts/rename-pbm-prefix.sh

# 3. Re-apply the fork's changes. Drop hunks for files upstream deleted or moved
#    to Swift (and Frameworks/, copied from master below), then apply 3-way
git apply -3 --binary /tmp/fork-delta.patch   # resolve conflicts to upstream's code
git rm -rq Frameworks/OMSDK_Prebidorg.xcframework && git checkout master -- Frameworks/OMSDK_Sellwild.xcframework
#    (run ./scripts/rename-omsdk-framework.sh instead if upstream shipped a new OMSDK binary)

# 4. Point leftover Prebid class references and Objective-C uses of Swift types at the fork's names
python3 scripts/map-objc-names.py

# 5. Find ObjC names the fork shares with upstream: build an SPM package that depends on both
#    (core + GAM event handlers), diff the @interface/@protocol/SWIFT_ENUM names in the generated
#    PrebidMobile-Swift.h / SellwildPrebidSDK-Swift.h (and the GAM pair), then prefix the shared ones:
python3 scripts/add-objc-prefix.py collisions.txt && python3 scripts/map-objc-names.py

# 6. Hunt for missed renames
grep -rn "PrebidMobile" SellwildPrebid/ EventHandlers/ --include="*.swift" --include="*.h" --include="*.m"
grep -rn "\bPBM" SellwildPrebid/ --include="*.h" -l
grep -rn '@objc(PB' SellwildPrebid/

# Then run the full Verification section above, commit, tag, push.
# The merge into master should keep upstream's history as a parent, so the next
# true-up's `git merge-base master upstream/master` finds the new base.
```

## Troubleshooting

- **"X is ambiguous for type lookup"** — a type exists in both `SellwildPrebidSDK` and `GoogleMobileAds`; fully qualify or add a typealias (`SellwildPrebidSDK.NativeAd`)
- **"'BannerView' is not a member type of class 'SellwildPrebid.SellwildPrebid'"** — module got renamed back to match the class name; module must stay `SellwildPrebidSDK`
- **Duplicate ObjC symbols when coexisting** — a new upstream `@objc` class or PBM file was missed by the rename scripts; grep as above
- **Private header not found in CocoaPods** — a header basename collides with upstream PrebidMobile's; rename it with an `SW` prefix
- **ObjC import errors** — check `SWSwiftImport.h` imports `SellwildPrebidSDK`, not `SellwildPrebid`
