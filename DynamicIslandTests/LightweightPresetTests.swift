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
import XCTest
@testable import Atoll

final class LightweightPresetTests: XCTestCase {
    private var savedSnapshot: LightweightPresetState!
    private var savedEnabled: Bool!
    private var savedSnapshotData: Data?

    override func setUp() {
        super.setUp()
        savedSnapshot = LightweightPreset.currentStateFromDefaults()
        savedEnabled = Defaults[.lightweightModeEnabled]
        savedSnapshotData = Defaults[.lightweightModeSnapshotData]
    }

    override func tearDown() {
        Defaults[.enableLockScreenMediaWidget] = savedSnapshot.enableLockScreenMediaWidget
        Defaults[.enableLockScreenWeatherWidget] = savedSnapshot.enableLockScreenWeatherWidget
        Defaults[.enableLockScreenFocusWidget] = savedSnapshot.enableLockScreenFocusWidget
        Defaults[.enableLockScreenReminderWidget] = savedSnapshot.enableLockScreenReminderWidget
        Defaults[.enableLockScreenTimerWidget] = savedSnapshot.enableLockScreenTimerWidget
        Defaults[.useMusicVisualizer] = savedSnapshot.useMusicVisualizer
        Defaults[.enableRealTimeWaveform] = savedSnapshot.enableRealTimeWaveform
        Defaults[.showAirPodsListeningModeChanges] = savedSnapshot.showAirPodsListeningModeChanges
        Defaults[.enableLLMUsageFeature] = savedSnapshot.enableLLMUsageFeature
        Defaults[.lightweightModeEnabled] = savedEnabled
        Defaults[.lightweightModeSnapshotData] = savedSnapshotData
        super.tearDown()
    }

    func test_applyLightweightDisablesAllHeavyFeaturesAndCapturesSnapshot() {
        let initial = LightweightPresetState(
            enableLockScreenMediaWidget: true,
            enableLockScreenWeatherWidget: true,
            enableLockScreenFocusWidget: true,
            enableLockScreenReminderWidget: true,
            enableLockScreenTimerWidget: true,
            useMusicVisualizer: true,
            enableRealTimeWaveform: true,
            showAirPodsListeningModeChanges: true,
            enableLLMUsageFeature: true
        )

        let result = LightweightPreset.applyLightweight(to: initial)

        XCTAssertEqual(result.snapshot, initial)
        XCTAssertEqual(result.state, .lightweight)
        XCTAssertFalse(result.state.enableLockScreenMediaWidget)
        XCTAssertFalse(result.state.enableLockScreenWeatherWidget)
        XCTAssertFalse(result.state.enableLockScreenFocusWidget)
        XCTAssertFalse(result.state.enableLockScreenReminderWidget)
        XCTAssertFalse(result.state.enableLockScreenTimerWidget)
        XCTAssertFalse(result.state.useMusicVisualizer)
        XCTAssertFalse(result.state.enableRealTimeWaveform)
        XCTAssertFalse(result.state.showAirPodsListeningModeChanges)
        XCTAssertFalse(result.state.enableLLMUsageFeature)
    }

    func test_restoreRestoresMixedEnabledAndDisabledFeatures() {
        let initial = LightweightPresetState(
            enableLockScreenMediaWidget: true,
            enableLockScreenWeatherWidget: false,
            enableLockScreenFocusWidget: true,
            enableLockScreenReminderWidget: false,
            enableLockScreenTimerWidget: true,
            useMusicVisualizer: false,
            enableRealTimeWaveform: true,
            showAirPodsListeningModeChanges: false,
            enableLLMUsageFeature: true
        )

        let (lightweight, snapshot) = LightweightPreset.applyLightweight(to: initial)
        XCTAssertEqual(lightweight, .lightweight)

        let restored = LightweightPreset.restore(from: snapshot)
        XCTAssertEqual(restored, initial)
    }

    func test_snapshotRoundTripsThroughJSONCoding() throws {
        let initial = LightweightPresetState(
            enableLockScreenMediaWidget: false,
            enableLockScreenWeatherWidget: true,
            enableLockScreenFocusWidget: false,
            enableLockScreenReminderWidget: true,
            enableLockScreenTimerWidget: false,
            useMusicVisualizer: true,
            enableRealTimeWaveform: false,
            showAirPodsListeningModeChanges: true,
            enableLLMUsageFeature: false
        )

        let data = try JSONEncoder().encode(initial)
        let decoded = try JSONDecoder().decode(LightweightPresetSnapshot.self, from: data)
        XCTAssertEqual(decoded, initial)
    }

    func test_decodingPartialSnapshotFallsBackToDefaults() throws {
        let partialJSON = Data(#"{"enableLockScreenMediaWidget":false,"enableLLMUsageFeature":true}"#.utf8)
        let decoded = try JSONDecoder().decode(LightweightPresetSnapshot.self, from: partialJSON)

        XCTAssertFalse(decoded.enableLockScreenMediaWidget)
        XCTAssertTrue(decoded.enableLockScreenWeatherWidget)
        XCTAssertTrue(decoded.enableLockScreenFocusWidget)
        XCTAssertTrue(decoded.enableLockScreenReminderWidget)
        XCTAssertTrue(decoded.enableLockScreenTimerWidget)
        XCTAssertTrue(decoded.useMusicVisualizer)
        XCTAssertFalse(decoded.enableRealTimeWaveform)
        XCTAssertTrue(decoded.showAirPodsListeningModeChanges)
        XCTAssertTrue(decoded.enableLLMUsageFeature)
    }

    func test_setEnabledPersistsSnapshotAndRestoresDefaults() {
        Defaults[.lightweightModeEnabled] = false
        Defaults[.lightweightModeSnapshotData] = nil
        Defaults[.enableLockScreenMediaWidget] = true
        Defaults[.enableLockScreenWeatherWidget] = false
        Defaults[.enableLockScreenFocusWidget] = true
        Defaults[.enableLockScreenReminderWidget] = false
        Defaults[.enableLockScreenTimerWidget] = true
        Defaults[.useMusicVisualizer] = true
        Defaults[.enableRealTimeWaveform] = true
        Defaults[.showAirPodsListeningModeChanges] = false
        Defaults[.enableLLMUsageFeature] = true

        LightweightPreset.setEnabled(true)

        XCTAssertTrue(Defaults[.lightweightModeEnabled])
        XCTAssertNotNil(Defaults[.lightweightModeSnapshotData])
        XCTAssertEqual(LightweightPreset.currentStateFromDefaults(), .lightweight)

        // Calling setEnabled(true) again must not clobber the saved pre-lightweight snapshot.
        LightweightPreset.setEnabled(true)
        LightweightPreset.setEnabled(false)

        XCTAssertFalse(Defaults[.lightweightModeEnabled])
        XCTAssertNil(Defaults[.lightweightModeSnapshotData])
        XCTAssertTrue(Defaults[.enableLockScreenMediaWidget])
        XCTAssertFalse(Defaults[.enableLockScreenWeatherWidget])
        XCTAssertTrue(Defaults[.enableLockScreenFocusWidget])
        XCTAssertFalse(Defaults[.enableLockScreenReminderWidget])
        XCTAssertTrue(Defaults[.enableLockScreenTimerWidget])
        XCTAssertTrue(Defaults[.useMusicVisualizer])
        XCTAssertTrue(Defaults[.enableRealTimeWaveform])
        XCTAssertFalse(Defaults[.showAirPodsListeningModeChanges])
        XCTAssertTrue(Defaults[.enableLLMUsageFeature])
    }

    func test_setEnabledTrueWhenAlreadyEnabledDoesNotResnapshotIfSnapshotMissing() {
        Defaults[.lightweightModeEnabled] = true
        Defaults[.lightweightModeSnapshotData] = nil
        Defaults[.enableLockScreenMediaWidget] = true

        LightweightPreset.setEnabled(true)

        XCTAssertTrue(Defaults[.lightweightModeEnabled])
        XCTAssertNil(Defaults[.lightweightModeSnapshotData])
        XCTAssertTrue(Defaults[.enableLockScreenMediaWidget])
    }
}
