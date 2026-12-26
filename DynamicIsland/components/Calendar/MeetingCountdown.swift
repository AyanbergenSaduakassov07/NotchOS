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

/// "Starts in N min" for meetings within the next hour; nil otherwise.
enum MeetingCountdown {
    static let windowSeconds: TimeInterval = 60 * 60

    static func label(until start: Date, now: Date) -> String? {
        let remaining = start.timeIntervalSince(now)
        guard remaining > 0, remaining <= windowSeconds else { return nil }
        let minutes = Int((remaining / 60).rounded(.up))
        return "Starts in \(minutes) min"
    }
}
