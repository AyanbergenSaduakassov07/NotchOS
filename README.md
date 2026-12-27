<div align="center">

<img src="docs/assets/hero-banner.svg" alt="NotchOS" width="100%" />

<br />
<br />

[![macOS](https://img.shields.io/badge/macOS-14.6%2B%20%7C%2026%20Liquid%20Glass-0A0C10?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-SwiftUI%20%2B%20AppKit-0A0C10?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Tests](https://img.shields.io/badge/DynamicIslandTests-345%20passing-0A0C10?style=flat-square)](#testing)
[![Telemetry](https://img.shields.io/badge/Telemetry-Local%20Only-0A0C10?style=flat-square)](SECURITY.md)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-0A0C10?style=flat-square)](LICENSE)

<p>
  <a href="#background">Background</a> ·
  <a href="#preview">Preview</a> ·
  <a href="#comparison-with-upstream-atoll">Comparison</a> ·
  <a href="#subsystems">Subsystems</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#repository-structure">Structure</a> ·
  <a href="#building-from-source">Build</a>
</p>

</div>

---

## Background

NotchOS started as a fork of [Ebullioscopic/Atoll](https://github.com/Ebullioscopic/Atoll) (`Atoll Optimized`). After using Atoll daily, I found several parts of the experience uncomfortable during regular development work on Apple Silicon: background `Timer` loops polling at 30 Hz and 60 Hz caused unnecessary idle wakeups, thumbnail and artwork caches grew without clear bounds, visual styling varied across panels, and everyday tools I wanted inside the notch were missing.

I rebuilt the application into NotchOS to address those gaps and tailor the feature set to my own workflow. The fork keeps upstream's core notch foundation while unifying the interface under an iOS 27 Liquid Glass design system (`AtollGlass`), moving animations to display-synced primitives, bounding memory usage, and adding a Teleprompter, Pomodoro cycles, meeting countdowns, local LLM quota tracking, and Lightweight Mode.

---

## Preview

<div align="center">
  <img src="docs/assets/notch-morph.gif" alt="NotchOS expansion animation showing media waveform, Pomodoro timer, and LLM quota status" width="90%" />
</div>

<br />

<div align="center">
  <img src="docs/assets/notch-anatomy.svg" alt="NotchOS four-state interaction blueprint" width="96%" />
</div>

<br />

<div align="center">
  <img src="docs/assets/bento-showcase.png" alt="NotchOS core subsystems overview" width="96%" />
</div>

---

## Comparison with Upstream Atoll

| Subsystem | Upstream Atoll | NotchOS |
| :--- | :--- | :--- |
| Surface styling | Per-view materials and corner radii | Shared `AtollGlass` (`GlassEffectContainer` on macOS 26+, tinted `.ultraThinMaterial` fallback on macOS 14.6 to 15) |
| Motion and accessibility | Inline spring literals across views | Centralized `MotionTokens` respecting system Reduce Motion |
| Waveform and marquee updates | 30 Hz and 60 Hz `Timer` polling | `TimelineView(.animation)` and `NSView.displayLink` (`CADisplayLink`) with timer tolerance |
| Cache and memory management | Unbounded thumbnail and TIFF copies | `NSCache` bounds on shelf thumbnails and `phys_footprint` cache purging via `MemoryUsageMonitor` |
| Power control | Manual per-feature toggles | `LightweightPreset` single-toggle snapshot that pauses and restores heavy background modules |
| CPU telemetry | Cumulative tick reads | Wrap-safe Mach CPU tick deltas with a real initial reading |
| Productivity tools | Basic notes and timer | Hover-aware Teleprompter, Pomodoro cycles, meeting countdowns, and LLM usage tracking with CSV export |

---

## Subsystems

### Design System and Motion (`AtollGlass` and `MotionTokens`)

All notch cards, popovers, OSDs, and Live Activities use a shared surface layer defined in [`DynamicIsland/components/Design/AtollGlass.swift`](DynamicIsland/components/Design/AtollGlass.swift). On macOS 26 and newer, surfaces render through native `GlassEffectContainer` and `.glassEffect` modifiers. On macOS 14.6 through 15, they fall back to a tinted `.ultraThinMaterial` layer with subtle edge strokes.

Transitions and HUD springs route through [`DynamicIsland/managers/MotionTokens.swift`](DynamicIsland/managers/MotionTokens.swift), which adapts curves when Reduce Motion is enabled in macOS Accessibility settings.

### Display-Synced Rendering and Sleep Governance

High-frequency visualizers and scrubbers no longer rely on unthrottled polling timers:
- `RealTimeWaveformScrubberView` uses SwiftUI `TimelineView(.animation)`.
- `RealTimeAudioSpectrum` and `ShelfMarqueeSelectionView` drive frame updates from `NSView.displayLink` (`CADisplayLink`).
- Remaining background timers in `AudioTap` and `MusicVisualizer` set explicit timer tolerances (`0.008s` and `0.05s`) so macOS can coalesce wakeups.
- `DisplaySleepObserver` suspends nonessential activity when the display sleeps.

### Memory Governance and Apple Silicon Telemetry

`MemoryUsageMonitor` tracks `phys_footprint` and purges recreatable caches when usage crosses the configured budget or when macOS raises a memory pressure event. Shelf thumbnails are bounded with `NSCache`, and album artwork fingerprinting avoids intermediate TIFF copies. CPU utilization computes wrap-safe Mach tick deltas from the first sample rather than reporting stale or zero initial values.

### Notes and Built-in Teleprompter

[`TeleprompterController`](DynamicIsland/components/Notch/TeleprompterController.swift) adds a teleprompter directly inside [`NotchNotesView`](DynamicIsland/components/Notch/NotchNotesView.swift) beneath the MacBook camera housing. It supports play/pause toggling, continuous autoscroll speed adjustment from `10` to `120 pt/s`, instant reset, and automatic pausing while the pointer hovers over the text.

### Lightweight Mode

Available under **Settings > General > UI Mode**, [`LightweightPreset`](DynamicIsland/managers/LightweightPreset.swift) snapshots the active configuration and pauses Lock Screen widgets, the music visualizer, AirPods listening-mode polling, and LLM background refresh. Turning Lightweight Mode off restores the previous settings snapshot.

### LLM Usage Tracking, Alerts, and CSV Export

[`NotchLLMUsageView`](DynamicIsland/components/Notch/NotchLLMUsageView.swift) displays local usage and quota buckets (5-hour window, Today, and Week) alongside top model breakdowns for Antigravity, Claude, and Codex. Optional threshold alerts (`QuotaAlertTracker` and `QuotaAlertNotifier`, disabled by default) notify when a quota threshold is crossed, and `UsageCSVExporter` exports usage records directly to CSV via a native save panel.

### Pomodoro, Calendar, File Shelf, and Utilities

- Timer popovers support structured Pomodoro focus and break cycles (`PomodoroCycle`).
- Calendar rows show live `"Starts in N min"` countdowns with conference-host matching for quick join actions.
- The File Shelf supports multi-file drag-and-drop, marquee selection, AirDrop, and LocalSend sharing.
- Clipboard history, Color Picker, Recording Live Activity, Network HUD, and custom Volume/Brightness OSDs share the `AtollGlass` container styling.

---

## Architecture

<div align="center">
  <img src="docs/assets/architecture-diagram.svg" alt="NotchOS three-layer architecture diagram" width="96%" />
</div>

<details>
<summary>Component dependency graph (Mermaid)</summary>

```mermaid
flowchart TB
    subgraph Presentation["Presentation (AtollGlass + MotionTokens)"]
        Hub["NotchHomeView / LiveActivities"]
        Notes["NotchNotesView + Teleprompter"]
        Stats["NotchStatsView / NotchLLMUsageView"]
        Shelf["NotchShelfView / ClipboardPanel"]
        HUD["CustomOSDView / InlineHUD"]
    end

    subgraph Governance["Managers & Controllers"]
        Light["LightweightPreset"]
        Mem["MemoryUsageMonitor"]
        LLM["LLMUsageManager + QuotaAlertTracker"]
        Tele["TeleprompterController + TimerManager"]
        Sleep["DisplaySleepObserver"]
    end

    subgraph System["macOS Native APIs"]
        Display["CADisplayLink / TimelineView"]
        Mach["Mach CPU Deltas / IOKit"]
        AppKit["NSDraggingSession / NSPasteboard"]
    end

    Presentation --> Governance
    Governance --> System
```

</details>

---

## Repository Structure

```text
NotchOS/
├── DynamicIsland/                      # Main macOS target (Swift, SwiftUI, AppKit)
│   ├── audio/                          # AudioTap and RealTimeAudioSpectrum (CADisplayLink)
│   ├── components/
│   │   ├── Design/                     # AtollGlass surface system and fallback materials
│   │   ├── Notch/                      # Notch views, TeleprompterController, Notes, Timer, Stats, LLM
│   │   ├── Shelf/                      # Drag-and-drop file shelf, marquee selection, LocalSend
│   │   ├── OSD/                        # CustomOSDView and VerticalHUDView
│   │   ├── Clipboard/ & ColorPicker/   # Adaptive popovers and panels
│   │   └── Settings/ & Onboarding/     # Preferences, UI Mode toggle, onboarding flow
│   ├── managers/                       # LightweightPreset, MemoryUsageMonitor, MotionTokens,
│   │                                   # DisplaySleepObserver, StatsManager, LLMUsage/
│   ├── MediaControllers/               # Apple Music, Spotify, YouTube Music, NowPlaying
│   └── Assets.xcassets/                # NotchOS icons and graphic assets
├── DynamicIslandTests/                 # Unit tests (345 tests across managers, UI models, and parsers)
├── DynamicIslandUITests/               # UI automation tests
├── DynamicIslandSamples/               # Extension and descriptor samples
├── docs/
│   ├── assets/                         # README visual assets, diagrams, and animations
│   ├── ARCHITECTURE.md                 # Subsystem breakdown
│   ├── FEATURE_PROPOSALS.md            # Feature backlog and completion log
│   └── PERFORMANCE_BASELINE.md         # Profiling notes and baselines
├── scripts/ & tests/                   # Build, privacy, and lifecycle scripts
├── .github/                            # CI workflows, issue templates, PR template
├── SECURITY.md                         # Local-first data handling policy
└── LICENSE                             # GNU General Public License v3.0
```

---

## Building from Source

### Requirements

- macOS 14.6 or later (macOS 26 or later for native `GlassEffectContainer`)
- Xcode 16 or later

### Build

```bash
git clone https://github.com/AyanbergenSaduakassov07/NotchOS.git
cd NotchOS
xcodebuild -project DynamicIsland.xcodeproj -scheme DynamicIsland -configuration Release -destination 'platform=macOS' build
```

### Testing

```bash
xcodebuild -project DynamicIsland.xcodeproj -scheme DynamicIsland -configuration Debug build-for-testing
xcodebuild -project DynamicIsland.xcodeproj -scheme DynamicIsland -configuration Debug test
```

The `DynamicIslandTests` suite contains 345 unit tests covering `LightweightPreset`, `TeleprompterController`, `MotionTokens`, `QuotaAlertTracker`, `UsageCSVExporter`, `PomodoroCycle`, and Antigravity keychain parsing.

---

## Contributing and Security

- Contributions are welcome through [CONTRIBUTING.md](CONTRIBUTING.md) and the [Pull Request Template](.github/PULL_REQUEST_TEMPLATE.md).
- Report bugs or propose changes via [`.github/ISSUE_TEMPLATE/`](.github/ISSUE_TEMPLATE).
- NotchOS runs locally with no analytics or remote telemetry. See [SECURITY.md](SECURITY.md) for details.

---

## License and Attribution

NotchOS is distributed under the **GNU General Public License v3.0 (GPL-3.0)** inherited from upstream [Ebullioscopic/Atoll](https://github.com/Ebullioscopic/Atoll). See [LICENSE](LICENSE) for full terms.
