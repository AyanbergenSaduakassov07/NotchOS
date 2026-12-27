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

import AppKit
import Foundation
import Darwin
import UserNotifications

@MainActor
final class MemoryUsageMonitor: NSObject, UNUserNotificationCenterDelegate {
    static let shared = MemoryUsageMonitor()

#if DEBUG
    private let thresholdBytes: UInt64 = 4 * 1_024 * 1_024 * 1_024
#else
    private let thresholdBytes: UInt64 = 1_024 * 1_024 * 1_024
#endif
    private static let softBudgetBytes: UInt64 = 400 * 1_024 * 1_024
    private lazy var policy = MemoryBudgetPolicy(softBudgetBytes: Self.softBudgetBytes, hardLimitBytes: thresholdBytes)
    private var pressureSource: DispatchSourceMemoryPressure?
    private let pollInterval: TimeInterval = 8 // Clamp within 5-10 seconds to limit battery impact
    private let restartCooldown: TimeInterval = 300
    private let logSampleInterval: TimeInterval = 300
    private var monitorTask: Task<Void, Never>?
    private var lastRestartAttempt: Date = .distantPast
    private var lastLogSample: Date = .distantPast

    func startMonitoring() {
        guard monitorTask == nil else { return }
        startPressureSource()
        monitorTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                await self.evaluateMemoryFootprint()
                do {
                    try await Task.sleep(for: .seconds(self.pollInterval))
                } catch {
                    break
                }
            }
        }
    }

    func stopMonitoring() {
        monitorTask?.cancel()
        monitorTask = nil
        pressureSource?.cancel()
        pressureSource = nil
    }

    private func startPressureSource() {
        let source = DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical], queue: .main)
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated {
                guard let self, let source = self.pressureSource else { return }
                let level = source.data.contains(.critical) ? "critical" : "warning"
                Logger.log("[MemoryMonitor] System memory pressure \(level); purging caches", category: .warning)
                self.purgeCaches()
            }
        }
        source.resume()
        pressureSource = source
    }

    private func evaluateMemoryFootprint() async {
        guard let usage = currentFootprint() else { return }
        switch policy.evaluate(footprint: usage) {
        case .purge:
            Logger.log("[MemoryMonitor] Footprint \(formatMegabytes(usage)) MB over budget; purging caches", category: .warning)
            purgeCaches()
        case .offerRestart:
            restartIfNeeded(currentUsage: usage)
        case .none:
            if Date().timeIntervalSince(lastLogSample) >= logSampleInterval {
                lastLogSample = Date()
                Logger.log("[MemoryMonitor] Footprint: \(formatMegabytes(usage)) MB", category: .memory)
            }
        }
    }

    /// Releases rebuildable caches only; nothing the user created is touched.
    private func purgeCaches() {
        ImageService.shared.purgeMemoryCache()
        URLCache.shared.removeAllCachedResponses()
        Task { await ThumbnailService.shared.clearCache() }
    }

    private func restartIfNeeded(currentUsage: UInt64) {
        let now = Date()
        guard now.timeIntervalSince(lastRestartAttempt) >= restartCooldown else {
            Logger.log("[MemoryMonitor] Usage \(formatMegabytes(currentUsage)) MB exceeds threshold but cooldown active", category: .warning)
            return
        }
        lastRestartAttempt = now
        // Plan A-3: purge already ran; offer a restart without interrupting work. Never automatic.
        Logger.log("[MemoryMonitor] Usage \(formatMegabytes(currentUsage)) MB >= \(formatMegabytes(thresholdBytes)) MB after purge. Offering restart.", category: .warning)
        postRestartNotice(currentUsage: currentUsage)
    }

    nonisolated private static let restartCategory = "atoll.memory.restart"
    nonisolated private static let restartAction = "atoll.memory.restart.now"

    private func postRestartNotice(currentUsage: UInt64) {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let action = UNNotificationAction(identifier: Self.restartAction, title: String(localized: "Restart Now"))
        center.setNotificationCategories([UNNotificationCategory(identifier: Self.restartCategory, actions: [action], intentIdentifiers: [])])
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Atoll memory usage is high")
        content.body = String(localized: "Using \(formatMegabytes(currentUsage)) MB (limit \(formatMegabytes(thresholdBytes)) MB). Click to restart.")
        content.categoryIdentifier = Self.restartCategory
        let request = UNNotificationRequest(identifier: Self.restartCategory, content: content, trigger: nil)
        center.requestAuthorization(options: [.alert]) { granted, error in
            guard granted else {
                Logger.log("[MemoryMonitor] Notification not allowed (\(error?.localizedDescription ?? "denied")); restart not offered", category: .warning)
                return
            }
            center.add(request) { error in
                if let error { Logger.log("[MemoryMonitor] Notice failed: \(error.localizedDescription)", category: .error) }
            }
        }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        let isRestart = response.notification.request.content.categoryIdentifier == Self.restartCategory
            && [Self.restartAction, UNNotificationDefaultActionIdentifier].contains(response.actionIdentifier)
        completionHandler()
        guard isRestart else { return }
        Task { @MainActor in MemoryUsageMonitor.shared.relaunchApplication() }
    }

    private func relaunchApplication() {
        let workspace = NSWorkspace.shared
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true

        let appURL = workspace.urlForApplication(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "") ?? Bundle.main.bundleURL

        workspace.openApplication(at: appURL, configuration: configuration) { _, error in
            if let error {
                Logger.log("[MemoryMonitor] Failed to launch replacement app: \(error.localizedDescription)", category: .error)
            }
            Task { @MainActor in
                NSApplication.shared.terminate(nil)
            }
        }
    }

    /// `phys_footprint` is what Activity Monitor's "Memory" column and jetsam use;
    /// `resident_size` counts shared and compressed pages differently.
    private func currentFootprint() -> UInt64? {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else {
            Logger.log("[MemoryMonitor] task_info failed with code \(result)", category: .error)
            return nil
        }
        return info.phys_footprint
    }

    private func formatMegabytes(_ bytes: UInt64) -> String {
        let mb = Double(bytes) / 1_048_576.0
        return String(format: "%.1f", mb)
    }
}
