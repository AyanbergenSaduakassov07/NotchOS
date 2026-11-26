# Issue Analysis

Status legend: **SRC** confirmed in source · **RUN** confirmed at runtime on the M5 · **UP** reported upstream, not reproduced here · **FIXED-DEV** fixed on `dev` after v2.3.3 · **HYP** hypothesis.

## Problem A — Memory and CPU

### A1. The "memory limit" is a hardcoded 1 GB RSS check that only offers a restart — SRC, RUN
`DynamicIsland/managers/MemoryUsageMonitor.swift`
- Threshold is a constant: 1 GiB release / 4 GiB debug. **There is no user setting** (grep of settings, Defaults keys and the installed binary's strings finds none).
- Measures `mach_task_basic_info.resident_size` (line ~117). RSS includes clean shared dyld pages, so it is not app-owned memory. The right metric is `TASK_VM_INFO.phys_footprint` (what Activity Monitor "Memory" and `footprint` report). Upstream: #869, open PR #918 (not merged).
- On exceedance it shows a modal `NSAlert` "Restart Now". No cache purge, no memory-pressure handling (`DispatchSource.makeMemoryPressureSource` is not used anywhere).
- Polls every 8 s forever.

### A2. Runaway footprint growth on the installed 2.3.3 — RUN, root cause HYP
Observed 2026-11-26 on PID 32205 (uptime 4d 23h 53m):
- `footprint`: **920 MB → 1,688 MB within ~1 minute**; 1,056 MB `MALLOC_SMALL` + 551 MB `MALLOC_LARGE` dirty. That is real app-owned memory, not the #869 RSS false positive.
- `ps`: **108 % CPU**.
- The process then exited and relaunched (new PID 46636, 80 MB). No crash report or jetsam record. Consistent with the A1 restart prompt being accepted. Cause not proven.
- The stack sample failed (process gone), so the allocating code path is **not captured**. Candidates below.

### A3. AirPods listening-mode log observer EOF busy loop — SRC (unfixed on dev), UP #891, HYP for A2's CPU
`BluetoothAudioManager.swift` ~2204–2222 (`AirPodsListeningModeLogObserver`):
- `readabilityHandler` returns on empty `availableData` without clearing itself. At EOF (child `log stream` exited) the handler fires continuously → 80–100 % CPU (upstream sample: `NSFileHandle fd_monitoring → availableData → fstat/read`).
- `stop()` terminates the process without clearing the handler.
- The observer child was running on this Mac at audit time. Matches the 108 % CPU seen. Related open PR #939 (stop log-stream helpers on quit).

### A4. Artwork TIFF serialisation spikes — SRC (unfixed on dev), UP #866, #915, #791
`FullScreenArtworkWindowManager.swift` 809–823: `imageFingerprint` → `encodeToPNG` → `image.tiffRepresentation`. For an app-icon fallback with 32 reps (16–2048 px) this builds a ~74 MB TIFF per call, several times per track change. Freed `MALLOC_LARGE` stays dirty. Same pattern at 826 and 881. This matches the 551 MB `MALLOC_LARGE` seen in A2.

### A5. Unbounded thumbnail cache — SRC, low expected impact
`components/Shelf/Services/ThumbnailService.swift:31` `[String: NSImage]` keyed by path×size, never evicted except `removeAll`/per-URL. Bounded in practice by shelf size; never purged on memory pressure.

### A6. Idle CPU above target — RUN
Fresh 2.3.3, notch closed, after 5–6 min: **1.2–1.4 % CPU, ~13 idle wakeups/s, 10 threads, 79–80 MB**. Contributors are not yet attributed (needs Instruments). Target <0.5 % is not met today.

### A7. Prior upstream memory fixes (already closed)
#701 / #710 (LLM usage providers ~1 GB), #594 (YouTube Music reconnect loop), #169 (SwiftUI render loop). Check that `dev` still contains them; no action planned.

## Problem B — Telemetry on M5

### B1. CPU temperature unavailable on M5 in installed 2.3.3 — SRC, RUN, FIXED-DEV
v2.3.3 `CPUSensorCollector` mapped `.m5` to the M4 key list. SMC probe on this Mac (148 `T*` keys read without root): **0 of 12** of those keys exist → temperature `nil`. `dev` commit `73c0d5b` switched to `Tp00…Tp0y`, of which **11 of 18 exist** (56–64 °C under light load). Primary keys `TC0D/E/F/P/H`: 0 of 5 exist.

### B2. Temperature validation accepts 0 °C and averages unrelated keys — SRC
`readTemperature()` accepts any value `< 110`. A key reporting 0 is averaged in and drags the value down. No lower bound, no plausibility window. On M5 only `Tp*` keys are used. `Te04/08/0C/0R` exist (likely E-cluster) and are ignored, so "CPU temperature" is in practice a P-cluster mean. That is undocumented.

### B3. No GPU temperature — SRC
No code reads it. On this M5, 29 `Tg*` keys exist (~54 °C, tightly grouped). Sensor semantics are not confirmed by Apple. Any GPU temperature would be labelled "estimated from SMC Tg* keys".

### B4. GPU breakdown is fabricated — SRC
`StatsManager.makeGPUBreakdown` (960–981): after render and tiler, the remainder is split **60 % "Compute", 25 % "Video", 15 % "Other"**. These are invented numbers shown in `GPUStatsDetailView` (rows at 123–125). That violates the "no fabricated readings" rule. Measured keys on M5 (`ioreg`): `Device Utilization %`, `Renderer Utilization %`, `Tiler Utilization %` — all present and correct.

### B5. CPU tick deltas can trap on wraparound; first sample is since-boot — SRC
`getCPULoadBreakdown` (810–813) subtracts `UInt32` `cpu_ticks` with `-`. If a counter wraps, Swift traps and the app crashes. Per-core (998–1001) uses `Int32` deltas, same risk. With no previous sample, it shows the since-boot average as if current. Fix: `&-`, and no value until two samples exist.

### B6. Stale values on failure — SRC
On a `KERN_SUCCESS` failure every collector returns the previous published value (`return cpuBreakdown`, `return (memoryUsage, memoryBreakdown)`), so stale data is shown as live indefinitely.

### B7. RAM formula — SRC, RUN: correct
`used = active + inactive + speculative + wired + compressor − purgeable − external`, page size from `vm_kernel_page_size` (16 KB). Probe against the Activity Monitor definition (`internal − purgeable + wired + compressor`): **8.90 GB vs 8.90 GB, delta 0.00 GB**. No change needed beyond a unit test. The user's "RAM inaccurate" report is **not reproduced**; still to compare visually against Activity Monitor's window.

### B8. CPU and GPU utilisation sources — SRC: sound
CPU uses `host_statistics(HOST_CPU_LOAD_INFO)` deltas, normalised 0–100 % system-wide (not process %). GPU uses IOAccelerator `PerformanceStatistics` "Device Utilization %", same as Stats. Inaccuracy reports beyond B4–B6 are **not reproduced** yet; cross-validation needs a running build.

## Problem C — File shelf

### C1. Drag-out broken / slow in installed 2.3.3 — UP #749, #842; FIXED-DEV (#682)
`dev` replaced semaphore waits (which deadlocked) with an AppKit `NSDraggingSource` writing `NSURL` (`Views/ShelfItemView.swift` 405–549). That offers `public.file-url` to Finder, browsers and Electron apps. v2.3.3 does not contain #682. #842 is still open; re-measure on `dev`.

### C2. Move semantics made opt-in — SRC (dev)
`sourceOperationMaskFor` returns `[.copy]` outside the app unless `allowMoveOnDrag` (default false). Finder can no longer silently move originals. Good, keep.

### C3. Already present on dev — SRC (runtime verification pending)
Multi-select (cmd/shift + marquee, `ShelfSelectionModel`, `ShelfMarqueeSelectionView` → covers #433), multi-item drag, security-scoped bookmarks with refresh, persistence (`ShelfPersistenceService`), Open, Open With, Quick Look, Reveal in Finder, Rename (via `NSSavePanel` + `moveItem`, which never overwrites), Copy, Copy Path, Share, AirDrop, LocalSend, Compress, Create PDF, image actions.

### C4. Gaps — SRC
- **Links dropped on the shelf are invisible but counted** — #902, open.
- **No "Copy to…" / "Move to…" destination actions** — not found.
- **No `NSFilePromiseReceiver`** — promised files (Mail attachments, Photos, some browsers) cannot be dropped in. Needs a runtime check.
- Deletion safety: `TrayDrop.delete` and `TemporaryFileStorageService.removeTemporaryFileIfNeeded` remove only app-owned copies/temp files (temp path is prefix-guarded). No path deletes an original. Keep it that way.
