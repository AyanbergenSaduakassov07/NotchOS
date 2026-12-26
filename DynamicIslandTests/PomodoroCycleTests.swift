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

final class PomodoroCycleTests: XCTestCase {
    func test_firstPhaseIsWorkOfConfiguredLength() {
        let cycle = PomodoroCycle()
        XCTAssertEqual(cycle.phase, .work)
        XCTAssertEqual(cycle.currentDuration, 25 * 60)
    }

    func test_afterWorkComesShortBreakUntilCycleIsComplete() {
        var cycle = PomodoroCycle()
        XCTAssertEqual(cycle.advance(), .shortBreak)
        XCTAssertEqual(cycle.advance(), .work)
        XCTAssertEqual(cycle.completedWorkSessions, 1)
    }

    func test_fourthWorkSessionIsFollowedByLongBreak() {
        var cycle = PomodoroCycle()
        var phases: [PomodoroCycle.Phase] = []
        for _ in 0..<8 { phases.append(cycle.advance()) }
        XCTAssertEqual(phases, [.shortBreak, .work, .shortBreak, .work, .shortBreak, .work, .longBreak, .work])
        XCTAssertEqual(cycle.completedWorkSessions, 4)
    }

    func test_breakDurationsFollowSettings() {
        let settings = PomodoroCycle.Settings(workMinutes: 50, shortBreakMinutes: 10, longBreakMinutes: 30, sessionsPerLongBreak: 2)
        var cycle = PomodoroCycle(settings: settings)
        XCTAssertEqual(cycle.currentDuration, 50 * 60)
        _ = cycle.advance()
        XCTAssertEqual(cycle.currentDuration, 10 * 60)
        _ = cycle.advance()
        _ = cycle.advance()
        XCTAssertEqual(cycle.phase, .longBreak)
        XCTAssertEqual(cycle.currentDuration, 30 * 60)
    }

    func test_zeroSessionsPerLongBreakDoesNotCrash() {
        var cycle = PomodoroCycle(settings: .init(sessionsPerLongBreak: 0))
        XCTAssertEqual(cycle.advance(), .longBreak)
    }

    func test_titleCountsFocusSessionsAndNamesBreaks() {
        var cycle = PomodoroCycle()
        XCTAssertEqual(cycle.title, "Focus 1 of 4")
        _ = cycle.advance()
        XCTAssertEqual(cycle.title, "Short break")
        _ = cycle.advance()
        XCTAssertEqual(cycle.title, "Focus 2 of 4")
    }

    func test_titleNamesLongBreakAfterFullCycle() {
        var cycle = PomodoroCycle()
        for _ in 0..<6 { _ = cycle.advance() }
        XCTAssertEqual(cycle.title, "Focus 4 of 4")
        _ = cycle.advance()
        XCTAssertEqual(cycle.title, "Long break")
    }
}
