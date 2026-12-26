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

final class AntigravityUsageAccumulatorTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    /// Price is 0.001 per token, so expected costs are easy to read.
    private func accumulator() -> AntigravityUsageAccumulator {
        AntigravityUsageAccumulator(now: now, calendar: utc) { _, input, output, _ in
            Double(input + output) * 0.001
        }
    }

    private func reply(
        id: String? = nil, model: String = "m", input: Int = 100, output: Int = 10,
        cacheRead: Int = 0, secondsAgo: TimeInterval = 60
    ) -> AntigravityReply {
        AntigravityReply(
            messageId: id, modelPlaceholder: model, inputTokens: input, outputTokens: output,
            cacheReadTokens: cacheRead, timestamp: now.addingTimeInterval(-secondsAgo)
        )
    }

    func test_ignores_replies_older_than_seven_days() {
        var acc = accumulator()
        acc.record(reply(input: 500, output: 0, secondsAgo: 8 * 86_400), model: "m")
        acc.record(reply(input: 100, output: 10, secondsAgo: 60), model: "m")
        XCTAssertEqual(acc.overall.week.totalTokens, 110)
    }

    func test_session_window_covers_only_the_last_five_hours() {
        var acc = accumulator()
        acc.record(reply(input: 100, output: 0, secondsAgo: 4 * 3_600), model: "m")
        acc.record(reply(input: 200, output: 0, secondsAgo: 6 * 3_600), model: "m")
        XCTAssertEqual(acc.overall.session.inputTokens, 100)
        XCTAssertEqual(acc.overall.week.inputTokens, 300)
    }

    func test_today_window_follows_the_calendar_day_not_the_last_24_hours() {
        // now is 2027-01-15 08:00 UTC; a reply at 23:00 the previous day is inside 24 h but not today.
        var acc = accumulator()
        acc.record(reply(input: 50, output: 0, secondsAgo: 9 * 3_600), model: "m")
        XCTAssertEqual(acc.overall.today.inputTokens, 0)
        XCTAssertEqual(acc.overall.week.inputTokens, 50)
    }

    func test_duplicate_message_ids_are_counted_once() {
        var acc = accumulator()
        acc.record(reply(id: "msg-1", input: 100, output: 10), model: "m")
        acc.record(reply(id: "msg-1", input: 100, output: 10), model: "m")
        acc.record(reply(id: nil, input: 5, output: 0), model: "m")
        acc.record(reply(id: nil, input: 5, output: 0), model: "m")
        XCTAssertEqual(acc.overall.week.inputTokens, 110)
    }

    func test_splits_totals_per_model() {
        var acc = accumulator()
        acc.record(reply(input: 100, output: 0), model: "gemini-3.7-flash-high")
        acc.record(reply(input: 40, output: 0), model: "claude-opus")
        acc.record(reply(input: 60, output: 0), model: "gemini-3.7-flash-high")
        XCTAssertEqual(acc.perModel["gemini-3.7-flash-high"]?.week.inputTokens, 160)
        XCTAssertEqual(acc.perModel["claude-opus"]?.week.inputTokens, 40)
        XCTAssertEqual(acc.overall.week.inputTokens, 200)
    }

    func test_cache_reads_are_capped_at_input_tokens_when_priced() {
        var received: [(input: Int, output: Int, cacheRead: Int)] = []
        var acc = AntigravityUsageAccumulator(now: now, calendar: utc) { _, input, output, cacheRead in
            received.append((input, output, cacheRead))
            return 0
        }
        acc.record(reply(input: 100, output: 5, cacheRead: 999), model: "m")
        XCTAssertEqual(received.first?.cacheRead, 100)
    }

    func test_model_without_a_price_marks_its_totals_unpriced() {
        var acc = AntigravityUsageAccumulator(now: now, calendar: utc) { model, _, _, _ in
            model == "priced" ? 1.5 : nil
        }
        acc.record(reply(input: 10, output: 0), model: "priced")
        acc.record(reply(input: 10, output: 0), model: "unknown")
        XCTAssertEqual(acc.perModel["priced"]?.week.hasUnpricedModel, false)
        XCTAssertEqual(acc.perModel["unknown"]?.week.hasUnpricedModel, true)
        XCTAssertEqual(acc.overall.week.costUSD, 1.5, accuracy: 1e-9)
        XCTAssertEqual(acc.overall.week.hasUnpricedModel, true)
    }

    func test_model_rows_sort_busiest_week_first_then_by_name() {
        var acc = accumulator()
        acc.record(reply(input: 10, output: 0), model: "b")
        acc.record(reply(input: 10, output: 0), model: "a")
        acc.record(reply(input: 90, output: 0), model: "c")
        XCTAssertEqual(acc.modelRows().map(\.model), ["c", "a", "b"])
    }
}

final class AntigravityReplyCacheTests: XCTestCase {
    private func reply(_ id: String) -> AntigravityReply {
        AntigravityReply(
            messageId: id, modelPlaceholder: "m", inputTokens: 1, outputTokens: 0,
            cacheReadTokens: 0, timestamp: Date(timeIntervalSince1970: 1_800_000_000)
        )
    }

    func test_retain_drops_conversations_the_language_server_no_longer_lists() {
        let cache = AntigravityReplyCache()
        cache.store(.init(stamp: "1", replies: [reply("a")]), for: "live")
        cache.store(.init(stamp: "1", replies: [reply("b")]), for: "gone")
        cache.retain(["live"])
        XCTAssertNotNil(cache.entry(for: "live"))
        XCTAssertNil(cache.entry(for: "gone"))
        XCTAssertEqual(cache.allReplies().map(\.messageId), ["a"])
    }
}
