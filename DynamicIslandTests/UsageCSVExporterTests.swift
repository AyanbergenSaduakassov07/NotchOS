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

final class UsageCSVExporterTests: XCTestCase {
    func test_emptyResultsProduceHeaderOnly() {
        XCTAssertEqual(UsageCSVExporter.csv(from: [:]), UsageCSVExporter.header + "\n")
    }

    func test_failedProvidersAreSkipped() {
        let csv = UsageCSVExporter.csv(from: [.codex: .failure("offline"), .claude: .loading])
        XCTAssertEqual(csv, UsageCSVExporter.header + "\n")
    }

    func test_successWritesPeriodQuotaAndModelRows() {
        let snapshot = UsageSnapshot(
            today: UsageTotals(inputTokens: 100, outputTokens: 20, costUSD: 0.5),
            week: UsageTotals(inputTokens: 700, outputTokens: 90, costUSD: 2.25),
            sessionLimit: UsageLimit(used: 45, limit: 100),
            modelTokens: [ModelTokenUsage(model: "gpt-x", today: UsageTotals(), week: UsageTotals(inputTokens: 5, outputTokens: 5, costUSD: 0.01))]
        )
        let lines = UsageCSVExporter.csv(from: [.codex: .success(snapshot)]).split(separator: "\n").map(String.init)
        XCTAssertEqual(lines, [
            UsageCSVExporter.header,
            "codex,today,100,20,0.5000,,",
            "codex,week,700,90,2.2500,,",
            "codex,session_quota,,,,45,",
            "codex,model:gpt-x,5,5,0.0100,,",
        ])
    }

    func test_unpricedModelLeavesCostEmpty() {
        let totals = UsageTotals(inputTokens: 1, outputTokens: 1, costUSD: 0, hasUnpricedModel: true)
        let csv = UsageCSVExporter.csv(from: [.cursor: .success(UsageSnapshot(week: totals))])
        XCTAssertTrue(csv.contains("cursor,week,1,1,,,"))
    }

    func test_escapesCommasQuotesAndNewlines() {
        XCTAssertEqual(UsageCSVExporter.escape("a,b"), "\"a,b\"")
        XCTAssertEqual(UsageCSVExporter.escape("say \"hi\""), "\"say \"\"hi\"\"\"")
        XCTAssertEqual(UsageCSVExporter.escape("plain"), "plain")
        XCTAssertEqual(UsageCSVExporter.escape("two\nlines"), "\"two\nlines\"")
    }
}
