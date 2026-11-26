# Dependency Audit

Source: `DynamicIsland.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` and `project.pbxproj`. No resolution or build was possible (no Xcode), so versions are as pinned in the repo.

## Swift packages

| Package | Pin | Used for | Verdict |
|---|---|---|---|
| Sparkle | ≥ 2.6.4 | auto-update from upstream appcast | **Keep linked, disable for the fork**: remove `SUFeedURL`, set `SUEnableAutomaticChecks = NO`, hide the update UI. Otherwise the fork would "update" itself into official Atoll. |
| Defaults | ≥ 9.0.2 | settings storage | keep |
| KeyboardShortcuts | — | global hotkeys | keep |
| LaunchAtLogin-Modern | — | login item | keep. Fork's own bundle id gives a separate login item |
| MacroVisionKit | — | full-screen app detection | keep |
| SkyLightWindow | branch | notch window above full-screen spaces (private SkyLight) | keep. Branch-pinned → record the resolved commit |
| AtollExtensionKit | branch | third-party extension API | keep. Branch-pinned |
| LottieUI | branch | Lottie animations | keep. Branch-pinned |
| Pow | — | SwiftUI effects | keep (visual identity) |
| swiftui-introspect | — | AppKit access from SwiftUI | keep |
| SwiftTerm | — | terminal tab | keep |
| open-meteo | — | weather | keep. Network call only when weather is enabled; not telemetry |
| swift-collections | — | data structures | keep |

Branch pins (SkyLightWindow, AtollExtensionKit, LottieUI) are not reproducible. Plan: freeze them to the commit `Package.resolved` records, without upgrading.

## Bundled binaries

| Item | Notes |
|---|---|
| `Frameworks/MediaRemoteAdapter.framework` + `mediaremote-adapter.pl` | Workaround for MediaRemote entitlement restrictions on macOS 15.4+. Runs as a perl child. Keep. |

## Network egress found in source (for the no-telemetry rule)

Sparkle appcast (disable), open-meteo weather (user feature), lyrics/artwork lookups (user feature), LLM usage providers (user feature, opt-in), LocalSend (LAN, user-initiated). **No analytics or crash-reporting SDK found.** Nothing to remove; none of it is added by this project.

## Licence and naming obligations

- GPL-3.0: the fork stays GPL-3.0. Keep `LICENSE`, `NOTICE`, the file headers and attribution to Atoll Contributors and boring.notch. Ship source with any distributed binary.
- `TRADEMARKS` / `COPYRIGHT_ASSETS`: "Atoll" name and original assets belong to their owners. **Personal use: fine.** Public redistribution: rename (no "Atoll" in the product name), use our own icon, and add a "not affiliated" notice. Decision deferred to the user.
- Signing: never use Team `9Y64TRM77N`. Sign with the user's own Apple Development identity, or ad-hoc (`-`) for local use. No notarization claim.

## Proposed additions

None. Every planned fix uses system frameworks already linked (Darwin/mach, IOKit, AppKit, Dispatch, UniformTypeIdentifiers).
