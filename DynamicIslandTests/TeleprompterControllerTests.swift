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

final class TeleprompterControllerTests: XCTestCase {
    func test_defaultStateUsesDefaultSpeedAndIsInactive() {
        let controller = TeleprompterController()
        XCTAssertFalse(controller.isActive)
        XCTAssertFalse(controller.isPlaying)
        XCTAssertFalse(controller.isHovering)
        XCTAssertEqual(controller.scrollSpeed, TeleprompterController.defaultSpeed)
        XCTAssertEqual(controller.scrollOffset, 0)
        XCTAssertFalse(controller.shouldAdvance)
    }

    func test_scrollSpeedIsClampedOnInitAndMutation() {
        var low = TeleprompterController(scrollSpeed: -25)
        XCTAssertEqual(low.scrollSpeed, TeleprompterController.speedRange.lowerBound)

        low.scrollSpeed = 500
        XCTAssertEqual(low.scrollSpeed, TeleprompterController.speedRange.upperBound)

        low.scrollSpeed = .nan
        XCTAssertEqual(low.scrollSpeed, TeleprompterController.defaultSpeed)

        let high = TeleprompterController(scrollSpeed: 999)
        XCTAssertEqual(high.scrollSpeed, TeleprompterController.speedRange.upperBound)

        let infinite = TeleprompterController(scrollSpeed: .infinity)
        XCTAssertEqual(infinite.scrollSpeed, TeleprompterController.defaultSpeed)
    }

    func test_shouldAdvanceRequiresActivePlayingAndNotHovering() {
        var controller = TeleprompterController(isActive: false, isPlaying: true, isHovering: false)
        XCTAssertFalse(controller.shouldAdvance)

        controller.isActive = true
        XCTAssertTrue(controller.shouldAdvance)

        controller.isHovering = true
        XCTAssertFalse(controller.shouldAdvance)

        controller.isHovering = false
        controller.isPlaying = false
        XCTAssertFalse(controller.shouldAdvance)

        controller.isPlaying = true
        XCTAssertTrue(controller.shouldAdvance)
    }

    func test_stepAdvancesSmoothlyBySpeedTimesDeltaTime() {
        var controller = TeleprompterController(
            isActive: true,
            isPlaying: true,
            isHovering: false,
            scrollSpeed: 40
        )

        let offset1 = controller.step(deltaTime: 0.5, contentHeight: 300, viewportHeight: 100)
        XCTAssertEqual(offset1, 20, accuracy: 0.001)
        XCTAssertEqual(controller.scrollOffset, 20, accuracy: 0.001)
        XCTAssertTrue(controller.isPlaying)

        let offset2 = controller.step(deltaTime: 1.25, contentHeight: 300, viewportHeight: 100)
        XCTAssertEqual(offset2, 70, accuracy: 0.001)
        XCTAssertTrue(controller.isPlaying)
    }

    func test_stepDoesNotAdvanceWhenPausedInactiveHoveringOrInvalidDelta() {
        var controller = TeleprompterController(isActive: true, isPlaying: true, isHovering: true, scrollSpeed: 60)
        XCTAssertEqual(controller.step(deltaTime: 1.0, contentHeight: 400, viewportHeight: 100), 0)

        controller.isHovering = false
        XCTAssertEqual(controller.step(deltaTime: 0, contentHeight: 400, viewportHeight: 100), 0)
        XCTAssertEqual(controller.step(deltaTime: -0.5, contentHeight: 400, viewportHeight: 100), 0)
        XCTAssertEqual(controller.step(deltaTime: .nan, contentHeight: 400, viewportHeight: 100), 0)
        XCTAssertTrue(controller.isPlaying)

        controller.isPlaying = false
        XCTAssertEqual(controller.step(deltaTime: 1.0, contentHeight: 400, viewportHeight: 100), 0)

        controller.isPlaying = true
        controller.isActive = false
        XCTAssertEqual(controller.step(deltaTime: 1.0, contentHeight: 400, viewportHeight: 100), 0)
    }

    func test_stepClampsAtBottomAndPauses() {
        var controller = TeleprompterController(
            isActive: true,
            isPlaying: true,
            isHovering: false,
            scrollSpeed: 100,
            scrollOffset: 150
        )

        let offset = controller.step(deltaTime: 1.0, contentHeight: 300, viewportHeight: 100)
        XCTAssertEqual(offset, 200, accuracy: 0.001)
        XCTAssertEqual(controller.scrollOffset, 200, accuracy: 0.001)
        XCTAssertFalse(controller.isPlaying)
    }

    func test_stepPausesAtZeroWhenContentFitsInViewport() {
        var controller = TeleprompterController(
            isActive: true,
            isPlaying: true,
            isHovering: false,
            scrollSpeed: 40,
            scrollOffset: 10
        )

        let offset = controller.step(deltaTime: 0.5, contentHeight: 80, viewportHeight: 120)
        XCTAssertEqual(offset, 0)
        XCTAssertEqual(controller.scrollOffset, 0)
        XCTAssertFalse(controller.isPlaying)
    }

    func test_resetJumpsBackToZeroWithoutClearingSettings() {
        var controller = TeleprompterController(
            isActive: true,
            isPlaying: false,
            isHovering: false,
            scrollSpeed: 64,
            scrollOffset: 185
        )

        controller.reset()
        XCTAssertEqual(controller.scrollOffset, 0)
        XCTAssertTrue(controller.isActive)
        XCTAssertFalse(controller.isPlaying)
        XCTAssertEqual(controller.scrollSpeed, 64)
    }
}
