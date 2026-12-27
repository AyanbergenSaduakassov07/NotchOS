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

/// Calls `onSleep` / `onWake` when the displays sleep and wake, so pollers stop
/// waking the CPU while nobody can see their output. Observers are removed on deinit.
final class DisplaySleepObserver {
    private let tokens: [NSObjectProtocol]

    init(onSleep: @escaping () -> Void, onWake: @escaping () -> Void) {
        let center = NSWorkspace.shared.notificationCenter
        tokens = [
            center.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { _ in onSleep() },
            center.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { _ in onWake() },
        ]
    }

    deinit {
        tokens.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
    }
}
