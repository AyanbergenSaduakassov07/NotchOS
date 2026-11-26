# Architecture Decisions

## ADR-001 Base on upstream `dev@7fd44e7` (approved 2026-11-26)
`Ebullioscopic/Atoll` `dev`, not v2.3.3 and not `Atoll-Labs/Atoll`. `dev` already contains the M5 temperature keys (`73c0d5b`) and the shelf drag-out rewrite (#682). Cost: 719 unreleased commits, so Phase 1 runs a regression pass before fixes.

## ADR-002 Fork identity and signing (approved 2026-11-26)
- Product "Atoll Optimized", bundle id `local.atolloptimized.app` (Debug `local.atolloptimized.app.dev`). Tests `local.atolloptimized.app.DynamicIslandTests`.
- `PRODUCT_MODULE_NAME = Atoll` is kept, so `@testable import Atoll` and upstream merges stay unchanged.
- Signing: ad-hoc (`-`), no team. Upstream Team `9Y64TRM77N` is removed from the app target. No notarization.
- Preferences live in the `local.atolloptimized.app` domain; official Atoll's settings are untouched.

## ADR-003 Sparkle never started
`SPUStandardUpdaterController(startingUpdater: false)`, `SUFeedURL` removed, `SUEnableAutomaticChecks = NO`. Framework stays linked; "Check for Updates…" stays in place, disabled. Rationale: the upstream appcast would replace the fork with the official build. Hiding the UI would change layouts for no gain.

## Known coexistence limits (not changed yet)
Running official Atoll and Atoll Optimized together:
- Both draw a notch. Run one at a time.
- The extension XPC mach service name `com.ebullioscopic.Atoll.xpc` is shared. Third-party extensions talk to whichever app registered it.
- Keychain service names (`com.Ebullioscopic.Atoll.Cider`, `.SpotifyLibrary`, `.new-api`) are shared. The fork may get a keychain access prompt for the official app's items.
- os_log subsystems still say `com.ebullioscopic.Atoll`. Filter by process "Atoll Optimized".
Change only if this causes a real problem; each rename breaks upstream merge parity.
