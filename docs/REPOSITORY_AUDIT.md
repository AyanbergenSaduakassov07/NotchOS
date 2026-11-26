# Repository Audit

Audit date: 2026-11-26. Auditor: Claude Code (Opus 5.5). Read-only except this `docs/` set.

## 1. Environment

| Item | Value |
|---|---|
| Hardware | MacBook Air `Mac17,3`, Apple M5, 4 P-cores + 6 E-cores, 16 GB, 16 KB pages |
| macOS | 26.6.2 (25G83) |
| Toolchain | Command Line Tools only, Swift 6.4. **Xcode is NOT installed** → `xcodebuild`, Instruments, XCTest unavailable locally |
| Disk free | 202 GB (Xcode fits) |
| Installed official app | `/Applications/Atoll.app`, `com.Ebullioscopic.Atoll` 2.3.3 (20260720004), Team `9Y64TRM77N`, Sparkle feed `raw.githubusercontent.com/Ebullioscopic/Atoll/main/Updates/appcast.xml`. Not modified. |

## 2. Which upstream

The spec names `Atoll-Labs/Atoll`. The **real upstream is `Ebullioscopic/Atoll`**:

| | Ebullioscopic/Atoll | Atoll-Labs/Atoll |
|---|---|---|
| Stars | 5,359 | 3 |
| Appcast of installed app | yes | no |
| Releases | v2.3.3 + pre-releases | none |
| Tests / CHANGELOG / docs | yes | no |
| History | default branch `dev` | `main`, unrelated history (1871 vs 1164 commits apart) |

Remotes in this clone: `upstream` = Ebullioscopic, `labs` = Atoll-Labs (reference only).

### Base commit choice

| Option | Commit | Has M5 temp fix | Has shelf drag-out fix (#682) | Risk |
|---|---|---|---|---|
| v2.3.3 stable | `e21cdf7` (2026-07-24) | no | no | old; two of three complaints already fixed after it |
| **`dev` HEAD (recommended)** | `7fd44e7a81df` (2026-11-26) | yes (`73c0d5b`) | yes (`2d2170c`) | 719 unreleased commits; needs full regression pass |

Recommendation: base on `dev@7fd44e7`. Rebuilding v2.3.3 means re-doing fixes upstream already made.

## 3. Repository structure (actual)

- `DynamicIsland.xcodeproj` — one app target `DynamicIsland` (product Atoll), `DynamicIslandTests`, `DynamicIslandUITests`.
- `DynamicIsland/` — 364 Swift files, ~117K lines.
  - `DynamicIslandApp.swift` — `@main`, Sparkle `SPUStandardUpdaterController`, `AppDelegate` (window creation per screen, `applicationDidFinishLaunching` starts managers incl. `MemoryUsageMonitor.shared.startMonitoring()` at line 877).
  - `ContentView.swift`, `DynamicIslandViewCoordinator.swift` — notch UI root and view routing.
  - `managers/` (105 files) — singletons: `StatsManager`, `MusicManager`, `BluetoothAudioManager`, `FullScreenArtworkWindowManager`, `MemoryUsageMonitor`, …
  - `components/` (165 files) — SwiftUI views; `components/Stats/*`, `components/Shelf/*`, `components/Notch/*`.
  - `utils/` — `SMC.swift`, `IOReportBridging.swift`, `CPUSensorCollector.swift`, `AppleHardwareInfo.swift`, `Logger.swift`.
  - `MediaControllers/` — per-source media controllers; `NowPlayingController` drives `mediaremote-adapter.pl` (perl child).
- `DynamicIslandTests/` — 23 XCTest files (media, lyrics, timers, clipboard…). None cover stats, memory or shelf.
- `tests/` — standalone Swift/Python regression scripts run by CI.
- `.github/workflows/ci.yml` — builds on `macos-15` and `macos-26` runners (`xcodebuild build`). Usable as a remote compile check.

## 4. Build, signing, update

| Setting | Value |
|---|---|
| Release bundle id | `com.Ebullioscopic.Atoll` |
| Debug bundle id | `com.Ebullioscopic.Atoll.dev` |
| Deployment target | macOS 14.6 (app) |
| `SWIFT_VERSION` | 5.0 language mode (CI note: source needs Swift 6.1+ compiler) |
| Signing | Debug: Apple Development, Team `9Y64TRM77N`; Release: Developer ID |
| Sandbox | **Not sandboxed** (no `com.apple.security.app-sandbox`); has temporary-exception mach-lookup and apple-events entitlements |
| Updater | Sparkle 2.x, feed URL in Info.plist; Release build phase re-signs Sparkle XPCs |

## 5. Runtime child processes (installed 2.3.3, observed)

1. `/usr/bin/log stream … "LsnM" …` — AirPods listening-mode observer (`BluetoothAudioManager`), **running although the feature setting was off** in the issue #891 report.
2. `/usr/bin/log stream … com.apple.mobiletimer.logging` — `SystemTimerBridge`.
3. `/usr/bin/perl mediaremote-adapter.pl … stream` — Now Playing.

## 6. Licensing summary

GPL-3.0 (`LICENSE`). `NOTICE`: derived from boring.notch (GPL-3.0); Lottie animation under Lottie Simple License. `TRADEMARKS`: "Atoll" is a trademark of its owners. `COPYRIGHT_ASSETS`: original assets © Atoll Contributors. Personal local use is fine; public redistribution under the Atoll name/icon is a separate decision (see DEPENDENCY_AUDIT.md).
