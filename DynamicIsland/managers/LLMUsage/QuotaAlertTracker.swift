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

/// A quota window that has reached the alert threshold.
struct QuotaAlert: Equatable {
    let provider: ProviderID
    /// "Session" (5 h window) or "Week" (7 d window).
    let window: String
    let usedFraction: Double
    let resetsAt: Date?

    var usedPercent: Int { Int((usedFraction * 100).rounded()) }
}

/// Reports each quota window once when it crosses the threshold, and again only after it resets.
struct QuotaAlertTracker {
    static let threshold = 0.9

    /// Window key -> when the window resets. Entries are forgotten once their reset has passed.
    private var firedWindows: [String: Date] = [:]

    mutating func alerts(for results: [ProviderID: UsageResult], now: Date) -> [QuotaAlert] {
        firedWindows = firedWindows.filter { $0.value > now }
        var alerts: [QuotaAlert] = []
        for provider in ProviderID.allCases {
            guard case let .success(snapshot) = results[provider] else { continue }
            let windows: [(name: String, limit: UsageLimit?)] = [
                ("Session", snapshot.sessionLimit),
                ("Week", snapshot.weekLimit),
            ]
            for (name, limit) in windows {
                guard let limit, limit.fraction >= Self.threshold else { continue }
                let key = "\(provider.rawValue)|\(name)|\(limit.resetsAt?.timeIntervalSince1970 ?? 0)"
                guard firedWindows[key] == nil else { continue }
                firedWindows[key] = limit.resetsAt ?? .distantFuture
                alerts.append(QuotaAlert(provider: provider, window: name, usedFraction: limit.fraction, resetsAt: limit.resetsAt))
            }
        }
        return alerts
    }
}
