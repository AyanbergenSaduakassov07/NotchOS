<div align="center">

<img src="docs/assets/hero-banner.svg" alt="NotchOS — Liquid Glass macOS Notch Hub" width="100%" />

<br />
<br />

[![macOS](https://img.shields.io/badge/macOS-14.6%2B%20%7C%2026%20Liquid%20Glass-0B0F19?style=for-the-badge&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-SwiftUI%20%2B%20AppKit-F05138?style=for-the-badge&logo=swift&logoColor=white)](https://swift.org)
[![Tests](https://img.shields.io/badge/Unit%20Tests-345%20Passing-10B981?style=for-the-badge&logo=checkmarx&logoColor=white)](#-testing--verification)
[![Zero Telemetry](https://img.shields.io/badge/Telemetry-100%25%20Local-38BDF8?style=for-the-badge&logo=shield&logoColor=white)](SECURITY.md)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-818CF8?style=for-the-badge)](LICENSE)

<br />

**A fast, custom-rebuilt macOS notch & menu-bar hub—crafted in native Swift, SwiftUI, and AppKit.**

[Why I Built This](#-why-i-built-notchos) · [Live Preview](#-live-preview) · [Features](#-features) · [Architecture](#-architecture) · [File Structure](#-repository-structure) · [Build from Source](#-building-from-source)

</div>

<p align="center">
  <img src="docs/assets/divider.svg" alt="" width="100%" />
</p>

## 💡 Why I Built NotchOS

> **The honest origin story:** I used [Atoll](https://github.com/Ebullioscopic/Atoll) every day—and while I loved the Dynamic Island concept on macOS, **Atoll wasn't comfortable for my daily workflow.**

Running it alongside heavy developer tools (Xcode, Claude Code, Codex, local servers, browsers) exposed real friction:
- **Polling overhead:** 60 Hz / 30 Hz background `Timer` loops woke the CPU unnecessarily even when idle or when the display slept.
- **Memory creep:** Unbounded thumbnail/artwork copies and missing cache limits pushed RAM higher than expected.
- **UI inconsistency & missing daily tools:** I wanted a cohesive **iOS 27 / Liquid Glass** surface, Reduce Motion support, and everyday tools I actually reach for—like a **Teleprompter** right under the webcam, **Pomodoro** cycles, **meeting countdowns**, **LLM quota tracking**, and a **one-toggle Lightweight Mode**.

So instead of settling, I forked Atoll (`Atoll Optimized`) and **rebuilt it into NotchOS**—keeping everything great about the notch experience while re-engineering the design system, rendering pipeline, and feature set to fit how I work.

---

## ✨ Live Preview

<div align="center">
  <img src="docs/assets/notch-morph.gif" alt="NotchOS Liquid Glass Morph & Live Hub Animation" width="88%" />
  <br />
  <sub><i>Smooth display-synced notch expansion with live audio waveform, Pomodoro focus timer, LLM quota status, and system telemetry.</i></sub>
</div>

<br />

<div align="center">
  <img src="docs/assets/bento-showcase.png" alt="NotchOS Bento Feature Showcase" width="94%" />
</div>

---

## ⚡ NotchOS vs. Legacy Atoll

<div align="center">
  <img src="docs/assets/performance-pipeline.svg" alt="NotchOS Performance Engineering vs Legacy Atoll" width="96%" />
</div>

<br />

| Area | Upstream Atoll | NotchOS |
| :--- | :--- | :--- |
| **Visual System** | Mixed per-view materials & radii | Unified **`AtollGlass`** (`GlassEffectContainer` on macOS 26+, tinted `.ultraThinMaterial` fallback on 14–15) |
| **Motion & Accessibility** | Scattered spring literals | Centralized **`MotionTokens`** with full **Reduce Motion** compliance |
| **Animation & Audio Sync** | 60 Hz / 30 Hz polling `Timer`s | **`TimelineView(.animation)`** & **`NSView.displayLink` (`CADisplayLink`)** + timer tolerance |
| **Memory Governance** | Unbounded caches & TIFF artwork copies | **`NSCache`**-bounded thumbnails + **`MemoryUsageMonitor`** (`phys_footprint` purge on pressure) |
| **Power Control** | Manual per-module toggling | **`LightweightPreset`** one-toggle snapshot & pause for heavy modules |
| **Daily Productivity** | Basic timer & notes | **Teleprompter** (hover-pause, 10–120 pt/s), **Pomodoro**, **Meeting countdowns**, **LLM Usage + CSV** |

---

## 🚀 Features

### 🎨 iOS 27 / Liquid Glass Design (`AtollGlass`)
Every notch card, popover, OSD, and Live Activity shares a single adaptive glass surface (`DynamicIsland/components/Design/AtollGlass.swift`):
- Uses native `GlassEffectContainer` and `.glassEffect` on **macOS 26+**.
- Gracefully falls back to a tinted `.ultraThinMaterial` surface with crisp specular strokes on **macOS 14.6–15**.
- Paired with `MotionTokens` (`DynamicIsland/managers/MotionTokens.swift`) so **Reduce Motion** is respected across notch expansions and HUDs.

### 🎙️ Notes & Built-in Teleprompter
Turn the area directly beneath your MacBook camera into a **distraction-free teleprompter** (`TeleprompterController.swift` + `NotchNotesView.swift`):
- Play / Pause autoscroll with adjustable speed (**10–120 pt/s**).
- **Automatic pause on pointer hover** so you can read or edit seamlessly, plus instant reset.

### 🔋 One-Toggle Lightweight Mode
Need maximum battery on a flight or during a heavy compile? Toggle **Settings → General → UI Mode → Lightweight** (`LightweightPreset.swift`):
- Snapshots your current preferences and pauses Lock Screen widgets, music visualizer, AirPods listening-mode polling, and LLM background refresh.
- Restores your exact previous setup cleanly when turned back off.

### 🤖 Local LLM Usage, Quota Alerts & CSV Export
Track **Antigravity**, **Claude**, and **Codex** usage directly from the notch (`NotchLLMUsageView.swift` + `LLMUsageManager`):
- **5-hour / Today / Week** quota buckets with animated gauges and top-model breakdown.
- Optional **threshold quota alerts** (`QuotaAlertTracker` / `QuotaAlertNotifier`, off by default).
- **One-click CSV export** (`UsageCSVExporter`) right from the usage card.

### ⏱️ Pomodoro, Calendar Countdowns & Live Activities
- **Pomodoro Focus & Break Cycles** (`PomodoroCycle` + `TimerManager`) integrated into the timer popover.
- **Meeting Countdowns** ("Starts in N min") with smart conference-host matching.
- **Live Activities & HUDs:** Music player with real-time waveform scrubber, Recording, LocalSend, Network connectivity, and custom Volume/Brightness OSDs.

### 📁 Native File Shelf, Clipboard & Color Picker
- **File Shelf:** Drag-and-drop staging with marquee selection, `NSCache`-bounded thumbnails, AirDrop, and LocalSend sharing.
- **Clipboard History:** Searchable history with pinned items and Light/Dark-adaptive panel.
- **Color Picker:** Instant format inspection and color history.

---

## 🏛️ Architecture

<div align="center">
  <img src="docs/assets/architecture-diagram.svg" alt="NotchOS System Architecture" width="96%" />
</div>

<details>
<summary><b>View interactive Mermaid dependency graph</b></summary>

```mermaid
flowchart TB
    subgraph UI["Presentation Layer (AtollGlass + MotionTokens)"]
        Hub["NotchHomeView / LiveActivities"]
        Notes["NotchNotesView + Teleprompter"]
        Stats["NotchStatsView & NotchLLMUsageView"]
        Shelf["NotchShelfView & ClipboardPanel"]
        HUD["CustomOSDView / InlineHUD"]
    end

    subgraph Managers["State & Governance Layer"]
        Light["LightweightPreset"]
        Mem["MemoryUsageMonitor (phys_footprint)"]
        LLM["LLMUsageManager + QuotaAlertTracker"]
        Tele["TeleprompterController & TimerManager"]
        Sleep["DisplaySleepObserver"]
    end

    subgraph Native["macOS Native Engines"]
        Display["CADisplayLink / TimelineView(.animation)"]
        Mach["Mach CPU Deltas & IOKit"]
        AppKit["NSDraggingSession / NSPasteboard"]
    end

    UI --> Managers
    Managers --> Native
```

</details>

---

## 📂 Repository Structure

```text
NotchOS/
├── DynamicIsland/                      # Core macOS application target (Swift / SwiftUI / AppKit)
│   ├── audio/                          # AudioTap & RealTimeAudioSpectrum (CADisplayLink)
│   ├── components/
│   │   ├── Design/                     # AtollGlass.swift — unified Liquid Glass & fallback surfaces
│   │   ├── Notch/                      # Notch views, TeleprompterController, Notes, Timer, Stats, LLM
│   │   ├── Shelf/                      # Drag-and-drop file shelf, marquee selection, LocalSend
│   │   ├── OSD/                        # CustomOSDView, VerticalHUDView
│   │   ├── Clipboard/ & ColorPicker/   # Adaptive popovers & panels
│   │   └── Settings/ & Onboarding/     # Preferences, UI Mode toggle, Welcome flow
│   ├── managers/                       # LightweightPreset, MemoryUsageMonitor, MotionTokens,
│   │                                   # DisplaySleepObserver, StatsManager, LLMUsage/
│   ├── MediaControllers/               # Apple Music, Spotify, YouTube Music, NowPlaying
│   └── Assets.xcassets/                # NotchOS icons & visual assets
├── DynamicIslandTests/                 # 345 unit tests (LightweightPreset, Teleprompter, MotionTokens, LLM)
├── DynamicIslandUITests/               # UI automation suite
├── DynamicIslandSamples/               # Sample extensions & descriptors
├── docs/
│   ├── assets/                         # README banners, animated GIFs, architecture SVGs
│   ├── ARCHITECTURE.md                 # Detailed subsystem map
│   ├── FEATURE_PROPOSALS.md            # Feature backlog & completion log
│   └── PERFORMANCE_BASELINE.md         # Profiling methodology & baselines
├── scripts/ & tests/                   # Build, privacy, and lifecycle verification scripts
├── .github/                            # CI workflows, Issue & PR templates
├── SECURITY.md                         # Local-first & zero-telemetry guarantee
└── LICENSE                             # GNU GPL v3.0
```

---

## 🛠️ Building from Source

### Requirements
- **macOS 14.6+** (macOS 26+ recommended for native `GlassEffectContainer`)
- **Xcode 16+** (Apple Silicon or Universal)

### Clone & Build

```bash
git clone https://github.com/AyanbergenSaduakassov07/NotchOS.git
cd NotchOS
xcodebuild -project DynamicIsland.xcodeproj -scheme DynamicIsland -configuration Release -destination 'platform=macOS' build
```

### 🧪 Testing & Verification

```bash
# Build test bundle
xcodebuild -project DynamicIsland.xcodeproj -scheme DynamicIsland -configuration Debug build-for-testing

# Run full unit test suite (345 tests)
xcodebuild -project DynamicIsland.xcodeproj -scheme DynamicIsland -configuration Debug test
```

---

## 🤝 Contributing & Security

- **Contributions:** Check [CONTRIBUTING.md](CONTRIBUTING.md) and open a PR using the [Pull Request Template](.github/PULL_REQUEST_TEMPLATE.md).
- **Bugs & Ideas:** Use the structured templates in [`.github/ISSUE_TEMPLATE/`](.github/ISSUE_TEMPLATE).
- **Privacy & Security:** NotchOS is 100% local-first with zero telemetry. See [SECURITY.md](SECURITY.md).

---

## 📜 License & Attribution

NotchOS is licensed under the **GNU General Public License v3.0 (GPL-3.0)**—see [LICENSE](LICENSE) for full terms.

- Built upon and inspired by **[Ebullioscopic/Atoll](https://github.com/Ebullioscopic/Atoll)** (`Atoll-Labs/Atoll`). Huge respect to the original Atoll authors and contributors for pioneering the macOS Dynamic Island foundation; NotchOS exists because I wanted to reshape and optimize that foundation for my own daily comfort.

<div align="center">
  <br />
  <sub>Crafted for Apple Silicon · Zero Telemetry · Built with ❤️ by <a href="https://github.com/AyanbergenSaduakassov07">Ayanbergen Saduakassov</a></sub>
</div>
