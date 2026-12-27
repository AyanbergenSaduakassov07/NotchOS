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

import CoreGraphics
import Foundation

/// Pure state and scroll math for Notes teleprompter playback.
struct TeleprompterController: Equatable {
    static let speedRange: ClosedRange<Double> = 10...120
    static let defaultSpeed: Double = 32

    var isActive: Bool
    var isPlaying: Bool
    var isHovering: Bool
    var scrollSpeed: Double {
        didSet {
            let clamped = Self.clampSpeed(scrollSpeed)
            if scrollSpeed != clamped {
                scrollSpeed = clamped
            }
        }
    }
    var scrollOffset: CGFloat

    init(
        isActive: Bool = false,
        isPlaying: Bool = false,
        isHovering: Bool = false,
        scrollSpeed: Double = TeleprompterController.defaultSpeed,
        scrollOffset: CGFloat = 0
    ) {
        self.isActive = isActive
        self.isPlaying = isPlaying
        self.isHovering = isHovering
        self.scrollSpeed = Self.clampSpeed(scrollSpeed)
        self.scrollOffset = max(0, scrollOffset.isFinite ? scrollOffset : 0)
    }

    var shouldAdvance: Bool {
        isActive && isPlaying && !isHovering
    }

    static func clampSpeed(_ speed: Double) -> Double {
        guard speed.isFinite else { return defaultSpeed }
        return min(max(speed, speedRange.lowerBound), speedRange.upperBound)
    }

    /// Advances `scrollOffset` for `deltaTime`, clamps to the scrollable range, and pauses at the end.
    @discardableResult
    mutating func step(
        deltaTime: TimeInterval,
        contentHeight: CGFloat,
        viewportHeight: CGFloat
    ) -> CGFloat {
        guard shouldAdvance, deltaTime.isFinite, deltaTime > 0 else {
            return scrollOffset
        }

        let maxOffset = max(0, contentHeight - viewportHeight)
        guard maxOffset > 0 else {
            scrollOffset = 0
            isPlaying = false
            return scrollOffset
        }

        let next = scrollOffset + CGFloat(scrollSpeed * deltaTime)
        if next >= maxOffset {
            scrollOffset = maxOffset
            isPlaying = false
        } else {
            scrollOffset = max(0, next)
        }
        return scrollOffset
    }

    mutating func reset() {
        scrollOffset = 0
    }
}
