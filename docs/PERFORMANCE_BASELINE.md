# Performance Baseline

## What was measurable

Xcode is not installed, so **no upstream build, Instruments, Leaks, Allocations, or XCTest run was possible**. The baseline below is the **official installed release** (`com.Ebullioscopic.Atoll` 2.3.3 build 20260720004, Developer ID signed) measured with CLI tools. A `dev@7fd44e7` Release build baseline comes after Xcode is installed (Step 4b below).

Machine: MacBook Air Mac17,3, M5 (4P+6E), 16 GB, macOS 26.6.2. Other load: normal dev workload (Claude Code, browsers). Enabled features: defaults plus `enableStatsFeature=1`, `showCpuGraph`, `statsStopWhenNotchCloses` (default true), stats interval default 1.0 s.

## Measurements (2026-11-26)

| Scenario | Metric | Value | Tool |
|---|---|---|---|
| Long uptime (4d 23h 53m), PID 32205 | Physical footprint | 920 MB, then **1,688 MB ~1 min later** | `footprint -p` |
| same | Breakdown | 1,056 MB MALLOC_SMALL, 551 MB MALLOC_LARGE, 16 MB IOSurface | `footprint -p` |
| same | CPU | **108.1 %** | `ps -o %cpu` |
| same | Outcome | Process exited and relaunched (no crash/jetsam report) | `pgrep`, DiagnosticReports |
| Fresh (5–6 min), notch closed, idle | Physical footprint | **79–80 MB** | `footprint`, `top` |
| same | CPU | **1.2–1.4 %** (11 samples × 3 s) | `top -l 11 -s 3` |
| same | Idle wakeups | **~13 /s** (Δidlew ≈ 40 per 3 s) | `top` |
| same | Threads | 10 | `top` |
| same | Child processes | 2× `/usr/bin/log stream`, 1× `perl mediaremote-adapter.pl` | `ps` |
| same | Hot stacks | idle waits; `__posix_spawn` present in 3 s sample | `sample` |

Raw captures (session scratchpad, not in repo): `footprint.txt`, `vmmap.txt`, `top_fresh.txt`, `sample_fresh.txt`.

## Telemetry accuracy probes (live, this M5)

| Check | Result |
|---|---|
| SMC `T*` keys readable without root | 148 |
| v2.3.3 M5 temp keys present | 0 / 12 → temperature unavailable |
| dev M5 temp keys present | 11 / 18, 56.4–63.6 °C |
| GPU keys (`ioreg IOAccelerator`) | Device 8 %, Renderer 8 %, Tiler 4 % (all present) |
| RAM: Atoll formula vs Activity Monitor definition | 8.90 GB vs 8.90 GB (Δ 0.00) |

## Not yet measured (needs Xcode)

Release-build baseline of `dev`, notch expand/collapse CPU, music on/off, visualizer on/off, stats on/off, shelf with N items, repeated drags, settings open/close, sleep/wake, 24 h soak, Energy Log, Allocations/Leaks, memory graph.

## Reproducible procedure

Use a Release build only. Quit the official Atoll first: both apps draw a notch, so running them together skews results.

```sh
P=$(pgrep -x "Atoll Optimized" || pgrep -x Atoll)
footprint -p $P | sed -n 2p                                   # physical footprint
top -l 21 -s 3 -pid $P -stats pid,cpu,mem,threads,idlew,power # 60 s CPU / wakeups
sample $P 5 -file /tmp/atoll-sample.txt                       # hot stacks
ps -o pid,ppid,%cpu,command -ax | awk -v p=$P '$2==p'         # helper processes
```

Per scenario: wait 2 min to settle, then take a 60 s `top` window and record median CPU, footprint at the end, and Δidlew/60. Soak: log `footprint` every 10 min via `launchd`/loop to CSV; record the actual duration completed.
