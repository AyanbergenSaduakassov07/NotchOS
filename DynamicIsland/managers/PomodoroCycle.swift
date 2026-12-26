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

/// Work and break phases of a Pomodoro session. Pure: TimerManager asks it for the next phase.
struct PomodoroCycle: Equatable {
    enum Phase: Equatable {
        case work
        case shortBreak
        case longBreak
    }

    struct Settings: Equatable {
        var workMinutes = 25
        var shortBreakMinutes = 5
        var longBreakMinutes = 15
        /// Work sessions per cycle; the break after the last one is the long break.
        var sessionsPerLongBreak = 4
    }

    private(set) var phase: Phase = .work
    /// Work sessions finished so far, shown as "Work 2/4" in the timer.
    private(set) var completedWorkSessions = 0
    let settings: Settings

    init(settings: Settings = .init()) {
        self.settings = settings
    }

    var currentDuration: TimeInterval {
        TimeInterval(minutes(for: phase) * 60)
    }

    /// Timer label, for example "Focus 2 of 4" or "Long break".
    var title: String {
        switch phase {
        case .work: return "Focus \(completedWorkSessions + 1) of \(settings.sessionsPerLongBreak)"
        case .shortBreak: return "Short break"
        case .longBreak: return "Long break"
        }
    }

    /// Moves past the phase that just finished and returns the phase to run next.
    mutating func advance() -> Phase {
        switch phase {
        case .work:
            completedWorkSessions += 1
            let isLongBreakDue = completedWorkSessions % max(settings.sessionsPerLongBreak, 1) == 0
            phase = isLongBreakDue ? .longBreak : .shortBreak
        case .shortBreak, .longBreak:
            phase = .work
        }
        return phase
    }

    func minutes(for phase: Phase) -> Int {
        switch phase {
        case .work: return settings.workMinutes
        case .shortBreak: return settings.shortBreakMinutes
        case .longBreak: return settings.longBreakMinutes
        }
    }
}
