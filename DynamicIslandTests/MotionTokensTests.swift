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

final class MotionTokensTests: XCTestCase {
    func test_reduceMotionReplacesEveryKindWithCrossfade() {
        for kind in MotionKind.allCases {
            XCTAssertEqual(
                MotionTokens.style(for: kind, reduceMotion: true),
                .fade(duration: MotionTokens.reducedFadeDuration),
                "\(kind) should crossfade when Reduce Motion is on"
            )
        }
    }

    func test_normalMotionUsesSpringForEveryKind() {
        for kind in MotionKind.allCases {
            guard case .spring = MotionTokens.style(for: kind, reduceMotion: false) else {
                return XCTFail("\(kind) should use a spring when Reduce Motion is off")
            }
        }
    }

    func test_stateChangeMatchesNotchOpenCurve() {
        XCTAssertEqual(
            MotionTokens.style(for: .stateChange, reduceMotion: false),
            .spring(response: 0.42, dampingFraction: 1.0)
        )
    }
}
