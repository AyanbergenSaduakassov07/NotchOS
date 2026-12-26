/*
 * Atoll (DynamicIsland)
 * Copyright (C) 2024-2026 Atoll Contributors
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 */

import XCTest
@testable import Atoll

final class MeetingCountdownTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    func test_showsWholeMinutesUntilStartWithinAnHour() {
        let start = now.addingTimeInterval(45 * 60)
        XCTAssertEqual(MeetingCountdown.label(until: start, now: now), "Starts in 45 min")
    }

    func test_roundsPartialMinutesUpSoItNeverReadsZero() {
        let start = now.addingTimeInterval(30)
        XCTAssertEqual(MeetingCountdown.label(until: start, now: now), "Starts in 1 min")
    }

    func test_hidesLabelMoreThanAnHourAhead() {
        let start = now.addingTimeInterval(90 * 60)
        XCTAssertNil(MeetingCountdown.label(until: start, now: now))
    }

    func test_hidesLabelOnceMeetingHasStarted() {
        XCTAssertNil(MeetingCountdown.label(until: now, now: now))
        XCTAssertNil(MeetingCountdown.label(until: now.addingTimeInterval(-60), now: now))
    }
}
