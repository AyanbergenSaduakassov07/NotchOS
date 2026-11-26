/*
 * Atoll (DynamicIsland)
 * Copyright (C) 2024-2026 Atoll Contributors
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program. If not, see <https://www.gnu.org/licenses/>.
 */

import Foundation

/// Decides what to do with a memory footprint sample. Pure, so it is unit tested.
/// Purge caches once when crossing the soft budget (re-armed after dropping below
/// `rearmFraction` of it); offer a restart only if still above the hard limit
/// right after a purge.
struct MemoryBudgetPolicy {
    enum Action: Equatable {
        case none
        case purge
        case offerRestart
    }

    let softBudgetBytes: UInt64
    let hardLimitBytes: UInt64
    var rearmFraction: Double = 0.85

    private(set) var purgeArmed = true
    private(set) var purgedSinceLastSample = false

    init(softBudgetBytes: UInt64, hardLimitBytes: UInt64) {
        precondition(softBudgetBytes < hardLimitBytes, "soft budget must be below the hard limit")
        self.softBudgetBytes = softBudgetBytes
        self.hardLimitBytes = hardLimitBytes
    }

    mutating func evaluate(footprint: UInt64) -> Action {
        let justPurged = purgedSinceLastSample
        purgedSinceLastSample = false

        if footprint < UInt64(Double(softBudgetBytes) * rearmFraction) {
            purgeArmed = true
            return .none
        }
        if footprint >= hardLimitBytes {
            if justPurged { return .offerRestart }
            purgedSinceLastSample = true
            purgeArmed = false
            return .purge
        }
        guard footprint >= softBudgetBytes, purgeArmed else { return .none }
        purgeArmed = false
        purgedSinceLastSample = true
        return .purge
    }
}
