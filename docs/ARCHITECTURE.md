# Architecture (as found, `dev@7fd44e7`)

Descriptive only. Nothing here is a proposed redesign.

## Process model

One non-sandboxed AppKit + SwiftUI app process plus three helper children (two `/usr/bin/log stream`, one `perl mediaremote-adapter.pl`). No XPC services of its own; Sparkle brings its own XPCs.

## Startup

`DynamicIslandApp.swift`
- `@main struct DynamicIslandApp` owns `SPUStandardUpdaterController` (Sparkle) and the `AppDelegate`.
- `AppDelegate.applicationDidFinishLaunching` (~696) creates one `DynamicIslandWindow` (borderless `NSPanel` subclass, `components/Notch/`) per screen via `createDynamicIslandWindow(for:with:)` (~408), registers it with `NotchSpaceManager` (SkyLightWindow space), then starts managers: `ScreenRecordingManager`, `DoNotDisturbManager`, `PrivacyIndicatorManager`, …, `MemoryUsageMonitor` (~877).

## UI layer

- `ContentView` — notch root view, hosted per window, bound to a `DynamicIslandViewModel`.
- `DynamicIslandViewCoordinator` — which tab/live activity is shown (home, shelf, stats, timers, …).
- `components/<Feature>/` — SwiftUI views per feature. Stats views: `components/Stats/*` (`GPUStatsDetailView`, graphs). Shelf views: `components/Shelf/Views/*`.
- Settings: `components/Settings/*` in a separate `SettingsWindowController`; persisted through `sindresorhus/Defaults` keys in `models/Constants.swift`.

## Managers (singletons, `managers/`)

| Concern | Type | Mechanism |
|---|---|---|
| System stats | `StatsManager` (1,544 lines) | main-runloop `Timer`, interval `statsUpdateInterval` (default 1.0 s); stops when the notch closes (`statsStopWhenNotchCloses`, default true). Collectors: `host_statistics`, `host_processor_info`, `host_statistics64`, IOAccelerator, `getifaddrs`, disk, process list (spawns `ps`/`top`), `CPUSensorCollector` (SMC temp + IOReport frequency). Publishes `@Published` histories (ring arrays, `maxHistoryPoints`). |
| Media | `MusicManager` + `MediaControllers/*` | MediaRemote via perl adapter stream; per-app controllers (Spotify, Apple Music, YouTube Music, Amazon Music…) |
| Bluetooth / AirPods | `BluetoothAudioManager` | IOBluetooth + `log stream` observer for listening mode |
| Lock-screen artwork | `FullScreenArtworkWindowManager` | renders artwork/wallpaper; PNG/TIFF encode for fingerprints |
| Memory watchdog | `MemoryUsageMonitor` | 8 s timer, RSS > 1 GB → restart alert |

## Shelf (`components/Shelf/`)

```
Drop in ──► DropService / DragDropView ──► ShelfStateViewModel (items, urlToItemCache)
                                              │            │
                                ShelfPersistenceService   ShelfSelectionModel (+Marquee)
                                (bookmarks on disk)        │
Drag out ◄── ShelfItemView.NSView (NSDraggingSource, NSURL writers) ◄── ShelfItemViewModel (actions, 1,266 lines)
                                              │
       ShelfActionService · QuickLookService · ThumbnailService · ImageProcessingService ·
       QuickShareService (AirDrop) · LocalSendService · TemporaryFileStorageService
```
- `ShelfItem.kind`: `.file(bookmarkData)`, `.text`, `.link`. Files are referenced by security-scoped bookmark, never copied, except temp items the app generates (converted images, PDFs, archives) under `NSTemporaryDirectory`.
- Legacy boring.notch types `TrayDrop`, `DropItem`, `DropItemView` remain alongside.

## Hardware access layer (`utils/`)

- `SMC.swift` — IOKit `AppleSMC` user client, read without root. Also contains fan **write** helpers. They are unused for monitoring and will not be called.
- `IOReportBridging.swift` — `@_silgen_name` bindings to private `libIOReport`.
- `AppleHardwareInfo` — platform from `machdep.cpu.brand_string`, cluster counts and frequency tables.

## Logging

`utils/Logger.swift` → `os_log`, subsystem `com.ebullioscopic.Atoll`, per-category loggers. Several files still use `print()`.
