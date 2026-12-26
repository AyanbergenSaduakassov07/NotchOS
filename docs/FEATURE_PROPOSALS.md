# Feature proposals borrowed from open-source projects

Status as of 2026-12-03. "Applied" means it's in this branch; everything else is a proposal. Licences: Atoll is GPL-3.0. Ideas and public APIs can be reused freely. Copied code must come from a GPL-compatible licence (MIT, BSD and Apache-2.0 all are) and keep its notice.

| # | Idea | Source | Status | Notes |
|---|---|---|---|---|
| 1 | Coding-agent live activity: Working / Approve? / Done | claude-island (Claude Code hooks → notch) | **Applied**: `tools/agent-activity/` | Uses Atoll's existing `atoll.*` RPC on 127.0.0.1:9020, so the app is unchanged. Covers Claude Code hooks and Codex `notify`. Sends only the folder basename. |
| 2 | Wider meeting-link detection, matched on domain suffix | MeetingBar (leits/MeetingBar, its service list) | **Applied**: `CalendarServiceProviding.isConferenceURL` | Also fixes a substring match: `host.contains("zoom.us")` accepted `zoom.us.example.com`. |
| 3 | Pause pollers while displays sleep | macOS power guidance; Stats (exelban/stats) does the same per module | **Applied**: `DisplaySleepObserver` used by clipboard, Bluetooth and brightness fallback | Brightness fallback polls every 0.15 s (~7 wakeups/s). |
| 4 | Timer tolerance on polling timers | Apple Energy Efficiency Guide | **Applied** on 11 timers | Animation, recording and countdown timers are left alone. |
| 5 | Run the process list only while it's visible | Stats samples processes per open popup | **Applied**: `begin/endWatchingProcesses` | Before: one `/bin/ps` spawn every stats tick. |
| 6 | Per-process CPU via libproc instead of `ps` | Stats, htop | **Rejected** | Measured: without root, `proc_pid_rusage` sees 491 of 675 processes and misses WindowServer and root daemons, so the top list would be wrong. |
| 7 | "Lightweight" preset: one toggle turns off lock-screen widgets, visualizer, AirPods log stream, LLM polling | Stats module toggles | Proposal | Needs a Settings row in Advanced, plus `Defaults` keys already used by each feature. |
| 8 | Pomodoro mode on `TimerManager` (work/break cycles, count in live activity) | Common in notch apps (e.g. boring.notch community requests) | Applied (2026-12-27) | `PomodoroCycle` state machine (unit-tested) drives `TimerManager.startPomodoro`; each finished phase hands over to the next and the timer label shows "Focus n of 4" or the break. Started from the timer popover. Not yet visually checked. |
| 9 | Teleprompter: autoscroll `NotchNotesView` | Notch apps such as Notchie / Moody | Proposal | Scroll speed slider; pause on hover. |
| 10 | Accept promised files (Mail, Photos) on the shelf | Apple `NSFilePromiseReceiver` sample | Proposal (= plan C-5) | Only if the C-1 matrix shows those drops failing. |
| 11 | 60 Hz `Timer`s → `TimelineView(.animation)` / `CADisplayLink` | SwiftUI / AppKit docs | Proposal | 4 sites (waveform scrubber, marquee selection, spectrum, AudioTap smoothing). They pause with the view and sync to the display. Needs on-device visual check. |
| 12 | Bluetooth connect via `IOBluetoothDevice.register(forConnectNotifications:)` instead of 3 s polling | IOBluetooth public API | Proposal | The current distributed-notification names look unofficial. Needs a test with real AirPods before polling is removed. |
| 13 | Meeting countdown "Starts in N min" in calendar event rows | Calendar apps | **Applied** (2026-12-27) | `MeetingCountdown.swift`, 4 unit tests. Shown within the next hour, refreshed each minute. Not visually checked. |
| 14 | iOS 27 / Liquid Glass styling, first slice | Apple Liquid Glass APIs (macOS 26+) | **Partly applied** (2026-12-27) | `components/Design/AtollGlass.swift` on the usage card, its export button and the timer sections, with a material fallback below macOS 26. Remaining: about 137 `Color.white` fills, 382 radius literals, 502 font literals. Not visually checked. |
