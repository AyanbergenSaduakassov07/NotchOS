/*
 * Atoll (DynamicIsland)
 * Copyright (C) 2024-2026 Atoll Contributors
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 */

import Defaults
import Foundation
import os

/// Snapshot of heavyweight feature flags paused when Lightweight Mode is enabled.
struct LightweightPresetState: Codable, Equatable, Sendable {
    var enableLockScreenMediaWidget: Bool
    var enableLockScreenWeatherWidget: Bool
    var enableLockScreenFocusWidget: Bool
    var enableLockScreenReminderWidget: Bool
    var enableLockScreenTimerWidget: Bool
    var useMusicVisualizer: Bool
    var enableRealTimeWaveform: Bool
    var showAirPodsListeningModeChanges: Bool
    var enableLLMUsageFeature: Bool

    init(
        enableLockScreenMediaWidget: Bool = true,
        enableLockScreenWeatherWidget: Bool = true,
        enableLockScreenFocusWidget: Bool = true,
        enableLockScreenReminderWidget: Bool = true,
        enableLockScreenTimerWidget: Bool = true,
        useMusicVisualizer: Bool = true,
        enableRealTimeWaveform: Bool = false,
        showAirPodsListeningModeChanges: Bool = true,
        enableLLMUsageFeature: Bool = false
    ) {
        self.enableLockScreenMediaWidget = enableLockScreenMediaWidget
        self.enableLockScreenWeatherWidget = enableLockScreenWeatherWidget
        self.enableLockScreenFocusWidget = enableLockScreenFocusWidget
        self.enableLockScreenReminderWidget = enableLockScreenReminderWidget
        self.enableLockScreenTimerWidget = enableLockScreenTimerWidget
        self.useMusicVisualizer = useMusicVisualizer
        self.enableRealTimeWaveform = enableRealTimeWaveform
        self.showAirPodsListeningModeChanges = showAirPodsListeningModeChanges
        self.enableLLMUsageFeature = enableLLMUsageFeature
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            enableLockScreenMediaWidget: try container.decodeIfPresent(Bool.self, forKey: .enableLockScreenMediaWidget) ?? true,
            enableLockScreenWeatherWidget: try container.decodeIfPresent(Bool.self, forKey: .enableLockScreenWeatherWidget) ?? true,
            enableLockScreenFocusWidget: try container.decodeIfPresent(Bool.self, forKey: .enableLockScreenFocusWidget) ?? true,
            enableLockScreenReminderWidget: try container.decodeIfPresent(Bool.self, forKey: .enableLockScreenReminderWidget) ?? true,
            enableLockScreenTimerWidget: try container.decodeIfPresent(Bool.self, forKey: .enableLockScreenTimerWidget) ?? true,
            useMusicVisualizer: try container.decodeIfPresent(Bool.self, forKey: .useMusicVisualizer) ?? true,
            enableRealTimeWaveform: try container.decodeIfPresent(Bool.self, forKey: .enableRealTimeWaveform) ?? false,
            showAirPodsListeningModeChanges: try container.decodeIfPresent(Bool.self, forKey: .showAirPodsListeningModeChanges) ?? true,
            enableLLMUsageFeature: try container.decodeIfPresent(Bool.self, forKey: .enableLLMUsageFeature) ?? false
        )
    }

    /// State with every tracked heavyweight feature turned off.
    static let lightweight = LightweightPresetState(
        enableLockScreenMediaWidget: false,
        enableLockScreenWeatherWidget: false,
        enableLockScreenFocusWidget: false,
        enableLockScreenReminderWidget: false,
        enableLockScreenTimerWidget: false,
        useMusicVisualizer: false,
        enableRealTimeWaveform: false,
        showAirPodsListeningModeChanges: false,
        enableLLMUsageFeature: false
    )
}

typealias LightweightPresetSnapshot = LightweightPresetState

/// Pure preset transitions and Defaults-backed persistence for Lightweight Mode.
enum LightweightPreset {
    private static let logger = os.Logger(subsystem: "com.ebullioscopic.Atoll", category: "LightweightPreset")

    /// Disables tracked heavy features and returns the updated state alongside the captured snapshot.
    static func applyLightweight(
        to state: LightweightPresetState
    ) -> (state: LightweightPresetState, snapshot: LightweightPresetSnapshot) {
        (state: .lightweight, snapshot: state)
    }

    /// Restores feature flags from a previously captured snapshot.
    static func restore(from snapshot: LightweightPresetSnapshot) -> LightweightPresetState {
        snapshot
    }

    /// Toggles Lightweight Mode in `Defaults`, capturing or restoring the user's previous settings.
    static func setEnabled(_ enabled: Bool) {
        if enabled {
            enableInDefaults()
        } else {
            disableInDefaults()
        }
    }

    /// Reads the current tracked feature flags from `Defaults`.
    static func currentStateFromDefaults() -> LightweightPresetState {
        LightweightPresetState(
            enableLockScreenMediaWidget: Defaults[.enableLockScreenMediaWidget],
            enableLockScreenWeatherWidget: Defaults[.enableLockScreenWeatherWidget],
            enableLockScreenFocusWidget: Defaults[.enableLockScreenFocusWidget],
            enableLockScreenReminderWidget: Defaults[.enableLockScreenReminderWidget],
            enableLockScreenTimerWidget: Defaults[.enableLockScreenTimerWidget],
            useMusicVisualizer: Defaults[.useMusicVisualizer],
            enableRealTimeWaveform: Defaults[.enableRealTimeWaveform],
            showAirPodsListeningModeChanges: Defaults[.showAirPodsListeningModeChanges],
            enableLLMUsageFeature: Defaults[.enableLLMUsageFeature]
        )
    }

    private static func enableInDefaults() {
        guard !Defaults[.lightweightModeEnabled] else {
            return
        }

        let current = currentStateFromDefaults()
        let (lightweight, snapshot) = applyLightweight(to: current)

        let encoded: Data
        do {
            encoded = try JSONEncoder().encode(snapshot)
        } catch {
            logger.error("Failed to encode lightweight mode snapshot: \(error.localizedDescription, privacy: .public)")
            return
        }

        Defaults[.lightweightModeSnapshotData] = encoded
        applyToDefaults(lightweight)
        Defaults[.lightweightModeEnabled] = true
    }

    private static func disableInDefaults() {
        if let data = Defaults[.lightweightModeSnapshotData] {
            do {
                let snapshot = try JSONDecoder().decode(LightweightPresetSnapshot.self, from: data)
                applyToDefaults(restore(from: snapshot))
            } catch {
                logger.error("Failed to decode lightweight mode snapshot: \(error.localizedDescription, privacy: .public)")
            }
        }

        Defaults[.lightweightModeSnapshotData] = nil
        Defaults[.lightweightModeEnabled] = false
    }

    private static func applyToDefaults(_ state: LightweightPresetState) {
        Defaults[.enableLockScreenMediaWidget] = state.enableLockScreenMediaWidget
        Defaults[.enableLockScreenWeatherWidget] = state.enableLockScreenWeatherWidget
        Defaults[.enableLockScreenFocusWidget] = state.enableLockScreenFocusWidget
        Defaults[.enableLockScreenReminderWidget] = state.enableLockScreenReminderWidget
        Defaults[.enableLockScreenTimerWidget] = state.enableLockScreenTimerWidget
        Defaults[.useMusicVisualizer] = state.useMusicVisualizer
        Defaults[.enableRealTimeWaveform] = state.enableRealTimeWaveform
        Defaults[.showAirPodsListeningModeChanges] = state.showAirPodsListeningModeChanges
        Defaults[.enableLLMUsageFeature] = state.enableLLMUsageFeature
    }
}
