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

final class QuotaAlertNotifierTests: XCTestCase {
    func test_requestIdentifierIsStablePerProviderAndWindow() {
        let alert = QuotaAlert(provider: .codex, window: "Week", usedFraction: 0.95, resetsAt: nil)
        let request = QuotaAlertNotifier.makeRequest(for: alert)
        XCTAssertEqual(request.identifier, "atoll.quota.codex.Week")
    }

    func test_bodyOmittedWhenResetTimeIsUnknown() {
        let alert = QuotaAlert(provider: .claude, window: "Session", usedFraction: 0.91, resetsAt: nil)
        let request = QuotaAlertNotifier.makeRequest(for: alert)
        XCTAssertTrue(request.content.body.isEmpty)
    }

    func test_bodyShowsResetTimeWhenKnown() {
        let alert = QuotaAlert(provider: .claude, window: "Session", usedFraction: 0.91, resetsAt: Date(timeIntervalSince1970: 1_800_000_000))
        let request = QuotaAlertNotifier.makeRequest(for: alert)
        XCTAssertTrue(request.content.body.hasPrefix("Resets "))
    }
}
