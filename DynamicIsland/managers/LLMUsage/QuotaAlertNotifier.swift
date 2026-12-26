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
import UserNotifications

/// Posts one local notification per quota alert. Permission is requested on first use.
enum QuotaAlertNotifier {
    static func post(_ alerts: [QuotaAlert]) {
        guard !alerts.isEmpty else { return }
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert]) { granted, error in
            guard granted else {
                if let error { Logger.log("[QuotaAlert] Notifications unavailable: \(error.localizedDescription)", category: .warning) }
                return
            }
            for alert in alerts {
                center.add(makeRequest(for: alert)) { error in
                    if let error { Logger.log("[QuotaAlert] Notice failed: \(error.localizedDescription)", category: .error) }
                }
            }
        }
    }

    static func makeRequest(for alert: QuotaAlert) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "\(alert.provider.displayName) \(alert.window.lowercased()) quota at \(alert.usedPercent)%")
        if let resetsAt = alert.resetsAt {
            let time = resetsAt.formatted(date: .abbreviated, time: .shortened)
            content.body = String(localized: "Resets \(time).")
        }
        let identifier = "atoll.quota.\(alert.provider.rawValue).\(alert.window)"
        return UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
    }
}
