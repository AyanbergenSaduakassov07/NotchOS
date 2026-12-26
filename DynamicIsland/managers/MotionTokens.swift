/*
 * Atoll (DynamicIsland)
 * Copyright (C) 2024-2026 Atoll Contributors
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 */

import SwiftUI

/// The four kinds of motion in the app. Each maps to one curve, so transitions share a feel.
enum MotionKind: CaseIterable {
    /// Notch open and close, panel swaps.
    case stateChange
    /// Pointer hover and press feedback.
    case hover
    /// Gauges, counters and progress fills.
    case value
    /// HUD value changes (volume, brightness).
    case feedback
}

/// A concrete curve, kept as plain values so the choice can be tested without SwiftUI.
enum MotionStyle: Equatable {
    case spring(response: Double, dampingFraction: Double)
    case fade(duration: Double)

    var animation: Animation {
        switch self {
        case let .spring(response, dampingFraction):
            return .spring(response: response, dampingFraction: dampingFraction)
        case let .fade(duration):
            return .easeInOut(duration: duration)
        }
    }
}

enum MotionTokens {
    /// Reduce Motion swaps every spring for a short crossfade, as Apple's accessibility guidance asks.
    static let reducedFadeDuration = 0.15

    /// Keeps a view's own curve normally; under Reduce Motion it becomes the short crossfade.
    static func curve(_ curve: Animation, reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: reducedFadeDuration) : curve
    }

    static func style(for kind: MotionKind, reduceMotion: Bool) -> MotionStyle {
        if reduceMotion { return .fade(duration: reducedFadeDuration) }
        switch kind {
        case .stateChange: return .spring(response: 0.42, dampingFraction: 1.0)
        case .hover: return .spring(response: 0.3, dampingFraction: 0.8)
        case .value: return .spring(response: 0.45, dampingFraction: 0.9)
        case .feedback: return .spring(response: 0.35, dampingFraction: 0.85)
        }
    }
}

private struct MotionModifier<Value: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let kind: MotionKind
    let value: Value

    func body(content: Content) -> some View {
        content.animation(MotionTokens.style(for: kind, reduceMotion: reduceMotion).animation, value: value)
    }
}

extension View {
    /// Animates changes to `value` with the shared curve for `kind`, honouring Reduce Motion.
    func motionAnimation<Value: Equatable>(_ kind: MotionKind, value: Value) -> some View {
        modifier(MotionModifier(kind: kind, value: value))
    }
}
