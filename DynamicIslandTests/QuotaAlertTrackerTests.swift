/*
 * Atoll (DynamicIsland)
 * Copyright (C) 2024-2026 Atoll Contributors
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 */

import Foundation
import XCTest
@testable import Atoll

final class QuotaAlertTrackerTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let resetA = Date(timeIntervalSince1970: 1_800_010_000)
    private let resetB = Date(timeIntervalSince1970: 1_800_100_000)

    private func results(sessionUsed: Double, resetsAt: Date?) -> [ProviderID: UsageResult] {
        let limit = UsageLimit(used: sessionUsed, limit: 100, resetsAt: resetsAt)
        return [.claude: .success(UsageSnapshot(sessionLimit: limit))]
    }

    func test_noAlertBelowThreshold() {
        var tracker = QuotaAlertTracker()
        XCTAssertTrue(tracker.alerts(for: results(sessionUsed: 89, resetsAt: resetA), now: now).isEmpty)
    }

    func test_alertFiresOnceWhenThresholdIsReached() {
        var tracker = QuotaAlertTracker()
        let first = tracker.alerts(for: results(sessionUsed: 95, resetsAt: resetA), now: now)
        XCTAssertEqual(first.map(\.window), ["Session"])
        XCTAssertEqual(first.first?.usedPercent, 95)
        XCTAssertTrue(tracker.alerts(for: results(sessionUsed: 97, resetsAt: resetA), now: now).isEmpty)
    }

    func test_alertFiresAgainAfterWindowReset() {
        var tracker = QuotaAlertTracker()
        _ = tracker.alerts(for: results(sessionUsed: 95, resetsAt: resetA), now: now)
        let afterReset = tracker.alerts(for: results(sessionUsed: 92, resetsAt: resetB), now: resetA.addingTimeInterval(1))
        XCTAssertEqual(afterReset.count, 1)
    }

    func test_ignoresFailedProviders() {
        var tracker = QuotaAlertTracker()
        let failed: [ProviderID: UsageResult] = [.codex: .failure("offline"), .claude: .loading]
        XCTAssertTrue(tracker.alerts(for: failed, now: now).isEmpty)
    }

    func test_weekWindowAlertsSeparatelyFromSession() {
        var tracker = QuotaAlertTracker()
        let snapshot = UsageSnapshot(
            sessionLimit: UsageLimit(used: 10, limit: 100, resetsAt: resetA),
            weekLimit: UsageLimit(used: 99, limit: 100, resetsAt: resetB)
        )
        let alerts = tracker.alerts(for: [.codex: .success(snapshot)], now: now)
        XCTAssertEqual(alerts.map(\.window), ["Week"])
    }

    func test_windowWithoutResetTimeAlertsOnlyOnce() {
        var tracker = QuotaAlertTracker()
        _ = tracker.alerts(for: results(sessionUsed: 100, resetsAt: nil), now: now)
        XCTAssertTrue(tracker.alerts(for: results(sessionUsed: 100, resetsAt: nil), now: now.addingTimeInterval(3600)).isEmpty)
    }
}
