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

/// Flattens usage results into CSV: one row per period, quota window and model.
enum UsageCSVExporter {
    static let header = "provider,row,input_tokens,output_tokens,cost_usd,used_percent,resets_at"

    static func csv(from results: [ProviderID: UsageResult]) -> String {
        var lines = [header]
        for provider in ProviderID.allCases {
            guard case let .success(snapshot) = results[provider] else { continue }
            lines += rows(for: provider, snapshot: snapshot)
        }
        return lines.joined(separator: "\n") + "\n"
    }

    private static func rows(for provider: ProviderID, snapshot: UsageSnapshot) -> [String] {
        var rows = [
            row(provider, "today", snapshot.today),
            row(provider, "week", snapshot.week),
        ]
        if let limit = snapshot.sessionLimit {
            rows.append(row(provider, "session_quota", limit: limit))
        }
        if let limit = snapshot.weekLimit {
            rows.append(row(provider, "week_quota", limit: limit))
        }
        rows += snapshot.modelTokens.map { row(provider, "model:\($0.model)", $0.week) }
        return rows
    }

    private static func row(_ provider: ProviderID, _ label: String, _ totals: UsageTotals) -> String {
        fields([
            provider.rawValue,
            label,
            String(totals.inputTokens),
            String(totals.outputTokens),
            costField(totals),
            "",
            "",
        ])
    }

    private static func row(_ provider: ProviderID, _ label: String, limit: UsageLimit) -> String {
        fields([
            provider.rawValue,
            label,
            "",
            "",
            "",
            String(Int((limit.fraction * 100).rounded())),
            limit.resetsAt.map { ISO8601DateFormatter().string(from: $0) } ?? "",
        ])
    }

    /// Empty when a model has no price, so an unknown cost is never read as zero.
    private static func costField(_ totals: UsageTotals) -> String {
        if totals.hasUnpricedModel { return "" }
        return String(format: "%.4f", totals.costUSD)
    }

    static func fields(_ values: [String]) -> String {
        values.map(escape).joined(separator: ",")
    }

    static func escape(_ value: String) -> String {
        guard value.contains(where: { ",\"\n\r".contains($0) }) else { return value }
        return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
