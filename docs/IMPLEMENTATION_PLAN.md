# Implementation Plan

Status: **awaiting approval**. Nothing below has been implemented. Issue IDs refer to `ISSUE_ANALYSIS.md`.

## 0. Preconditions

| # | Step | Owner |
|---|---|---|
| 0.1 | Install Xcode (App Store) and run `sudo xcodebuild -license accept`, `xcodebuild -runFirstLaunch` | **user** |
| 0.2 | Approve base `dev@7fd44e7` (vs v2.3.3) | **user** |
| 0.3 | Approve fork identity: name **"Atoll Optimized"**, bundle id **`local.atolloptimized.app`** (debug `…app.dev`), ad-hoc / own Apple Development signing | **user** |
| 0.4 | Branch `optimized/main` from the base. One small commit per fix. No force pushes, no history rewrites | me |

## Phase 1 — Fork identity and baseline (no behaviour change)

1. Separate bundle id, product name, OS log subsystem; no Team `9Y64TRM77N`. Prefs domain becomes separate automatically, so official Atoll settings are untouched.
2. Sparkle: remove `SUFeedURL`, disable automatic checks, hide the "Check for Updates" UI. Library stays linked.
3. Freeze branch-pinned packages to resolved commits.
4. Build Release with Xcode. Run existing `DynamicIslandTests` + `tests/` scripts and record pass/fail **before** any fix.
5. Baseline the `dev` Release build with the `PERFORMANCE_BASELINE.md` procedure (idle, notch open, music, stats on, shelf 20 items, 30 drags), plus Instruments Allocations/Leaks on a 30 min session.

**Accept:** builds; runs next to `/Applications/Atoll.app` with separate prefs; no network call to the appcast (checked with `nettop`/Little Snitch-style observation); baseline numbers recorded.

## Phase 2 — Workstream A: memory and CPU

| Step | Fix | Issue | Test |
|---|---|---|---|
| A-1 | AirPods log observer: on empty `availableData` set `readabilityHandler = nil` and restart with backoff (max 1/30 s); clear the handler in `stop()`; start the observer only when the listening-mode feature is enabled. Apply the same EOF guard to the other 5 `readabilityHandler` sites. Port PR #939's quit cleanup. | A3 | Unit: kill the child → handler cleared, CPU flat. Manual: `kill` the `log` child, `top` shows <1 % within 5 s |
| A-2 | Artwork: fingerprint from a downscaled `CGImage` (≤ 64 px) instead of full PNG. Encode via `NSBitmapImageRep`/`CGImageDestination` from the best single rep, never `tiffRepresentation` of multi-rep images. Same at `FullScreenArtworkWindowManager` 826/881. | A4 | Unit: 32-rep icon → fingerprint stable, peak alloc <5 MB (Allocations) |
| A-3 | Replace `MemoryUsageMonitor`: `phys_footprint` (port PR #918 + its tests); `DispatchSource.makeMemoryPressureSource(.warning/.critical)` → purge caches (thumbnails, artwork, lyrics); soft budget (default 400 MB, user-adjustable in Settings ▸ Advanced, existing control styles) with hysteresis (re-arm below 80 %); on exceedance purge first, then a **non-modal** notice offering restart. No forced or automatic restart. | A1 | Unit: threshold/hysteresis state machine; footprint value ≈ `footprint -p` ±5 % |
| A-4 | `ThumbnailService` cache → `NSCache` with `totalCostLimit`, purged on pressure. | A5 | Unit: eviction under limit |
| A-5 | Only after Instruments evidence: idle wakeup sources (timers with no tolerance, polling with the notch closed). Add `timer.tolerance` to existing timers; no structural change. | A6 | Idle ≤ 0.5 % CPU, wakeups measured before/after |
| A-6 | Reproduce A2: 24 h soak with music + AirPods, `footprint` logged every 10 min. If growth persists after A-1/A-2, diagnose with Allocations generations before any further change. | A2 | Soak CSV |

## Phase 3 — Workstream B: telemetry accuracy

| Step | Fix | Issue |
|---|---|---|
| B-1 | CPU ticks: `&-` wrapping deltas (total and per-core); return `nil`/"—" until the second sample; never show since-boot averages as current. | B5 |
| B-2 | On read failure publish `nil` (UI shows "—"), not the previous value; log once per failure streak. | B6 |
| B-3 | Temperature: accept 10–110 °C only; median of valid keys instead of mean; keep `dev`'s M5 `Tp*` list and add an E-cluster (`Te*`) value **only if** labelled separately. Show "—" when no valid key. | B2 |
| B-4 | Remove the fabricated Compute/Video/Other rows; show Device, Renderer and Tiler % exactly as IOAccelerator reports. Layout spacing unchanged (the same row component, fewer rows). | B4 |
| B-5 | GPU temperature: **off by default and not shown** unless a validation run shows `Tg*` tracks GPU load (≥ +5 °C under a Metal stress load vs idle, while `Tp*` stays flat). If shown, label "GPU (SMC sensors)". | B3 |
| B-6 | Unit tests for the RAM formula (fixed `vm_statistics64` fixture → expected GB) and the CPU delta maths, including wrap. | B7, B5 |
| B-7 | Validation: side-by-side with Activity Monitor (CPU %, memory used), `powermetrics` (frequency, GPU active residency; run by the user with sudo, read-only, not required by the app) for 10 min idle + 10 min load. Accept CPU ±3 pp, RAM ±0.1 GB, GPU ±5 pp. | — |

## Phase 4 — Workstream C: shelf

| Step | Change | Issue |
|---|---|---|
| C-1 | Runtime matrix on the `dev` build: drag out to Finder, Desktop, Safari upload, Chrome upload, Mail, Slack/Electron, Terminal; multi-item; cmd-drag; drop of 1/50/500 files; timings. Fix only what fails. | C1 |
| C-2 | Show link items (#902): reuse the existing item tile with the link favicon/SF Symbol. | C4 |
| C-3 | Context-menu "Copy to…" and "Move to…" via `NSOpenPanel` (choose folder). Conflict → ask (Keep Both / Replace / Skip); never silent overwrite. Move updates the stored bookmark. | C4 |
| C-4 | "Clear Shelf" (existing menu style; removes references only, never files; confirm when > 10 items). | C4 |
| C-5 | Accept promised files via `NSFilePromiseReceiver` into an app-owned folder (Application Support), only if C-1 shows Mail/Photos drops fail. | C4 |
| C-6 | If drops of many files are slow (#842): move bookmark creation and thumbnailing off the main actor, batch the UI updates. | C1 |

**Data-safety invariants (each gets a test):** removing an item never deletes the original; app-owned temp files are deleted only under their temp/app-support prefix; no `replaceItem`/overwrite without explicit choice; no file paths or contents in logs.

## Phase 5 — Workstream D: hardening and handoff

1. Regression pass: every existing feature toggled once (checklist from Settings tabs), existing tests green.
2. Final measurements against Phase 1 baseline: same procedure, same scenarios, table of before/after.
3. 24 h soak result reported with the actual duration achieved.
4. Docs: `CLAUDE.md`, `AGENTS.md`, `docs/TASK_TRACKER.md`, `docs/ARCHITECTURE_DECISIONS.md` (base choice, monitor redesign, GPU-breakdown removal, temp key policy), `README` fork notice + GPL source note.

## Targets (verified only by measurement; stated as goals, not claims)

| Metric | Baseline (2.3.3) | Target |
|---|---|---|
| Idle CPU, notch closed | 1.2–1.4 % | ≤ 0.5 % |
| Idle footprint | 80 MB | ≤ 100 MB after 24 h |
| 24 h growth | up to 1.7 GB seen | < 50 MB |
| CPU at helper EOF | 80–108 % | < 1 % |
| CPU temp on M5 | unavailable | valid, ±2 °C of the SMC keys it claims to use |
| Fabricated readings | 3 GPU rows | 0 |

## Risks

| Risk | Mitigation |
|---|---|
| `dev` carries unreleased regressions | Phase 1 regression pass before any fix; issues found are logged, fixed only if in scope |
| SMC key semantics on M5 are undocumented | Only show values validated against load; label sources; "—" over guessing |
| Private APIs (IOReport, SkyLight, MediaRemote) change in a macOS update | Unchanged from upstream; failures degrade to "—", never crash |
| Without Xcode nothing proceeds | Step 0.1; CI on `macos-26` runners can compile-check meanwhile, if the user allows pushing a branch to a personal fork |
| Two notch apps running at once | Quit official Atoll during tests; document it |
