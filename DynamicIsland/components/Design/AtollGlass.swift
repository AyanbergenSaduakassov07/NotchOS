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

/// Corner radii for Atoll surfaces. Nested surfaces use the outer radius minus their inset,
/// so the curves stay concentric.
enum AtollRadius {
    static let small: CGFloat = 8
    static let card: CGFloat = 12
    static let panel: CGFloat = 18
}

extension View {
    /// Liquid Glass on macOS 26 and later. Earlier systems get a material with a hairline edge.
    @ViewBuilder
    func atollGlass<S: InsettableShape>(_ shape: S, tint: Color? = nil) -> some View {
        if #available(macOS 26.0, *) {
            self.glassEffect(AtollGlassStyle.glass(tint: tint), in: shape)
        } else {
            self
                .background(shape.fill(.ultraThinMaterial))
                .overlay(shape.strokeBorder(.white.opacity(0.12), lineWidth: 0.5))
        }
    }

    /// The system glass button style on macOS 26 and later, `.bordered` before that.
    @ViewBuilder
    func atollGlassButton() -> some View {
        if #available(macOS 26.0, *) {
            self.buttonStyle(.glass)
        } else {
            self.buttonStyle(.bordered)
        }
    }
}

@available(macOS 26.0, *)
private enum AtollGlassStyle {
    static func glass(tint: Color?) -> Glass {
        guard let tint else { return .regular }
        return Glass.regular.tint(tint)
    }
}
