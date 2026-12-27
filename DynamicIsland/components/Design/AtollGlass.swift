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

/// Semantic surface and ink tokens for Liquid Glass and dark notch surfaces.
enum AtollSurface {
    static let hairline = Color.white.opacity(0.12)
    static let hairlineStrong = Color.white.opacity(0.22)
    static let subtleFill = Color.white.opacity(0.06)
    static let hoverFill = Color.white.opacity(0.12)
    static let mutedText = Color.white.opacity(0.65)
    static let secondaryText = Color.white.opacity(0.45)
}

/// Groups adjacent Liquid Glass surfaces on macOS 26+ so they sample and morph together.
struct AtollGlassContainer<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: () -> Content

    init(spacing: CGFloat = 10, @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.content = content
    }

    var body: some View {
        if #available(macOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content()
            }
        } else {
            content()
        }
    }
}

extension View {
    /// Liquid Glass on macOS 26 and later. Earlier systems get a material with a hairline edge.
    @ViewBuilder
    func atollGlass<S: InsettableShape>(_ shape: S, tint: Color? = nil, interactive: Bool = false) -> some View {
        if #available(macOS 26.0, *) {
            self.glassEffect(AtollGlassStyle.glass(tint: tint, interactive: interactive), in: shape)
        } else {
            self
                .background {
                    ZStack {
                        shape.fill(.ultraThinMaterial)
                        if let tint {
                            shape.fill(tint.opacity(0.22))
                        }
                    }
                }
                .overlay {
                    shape
                        .strokeBorder(tint?.opacity(0.35) ?? AtollSurface.hairline, lineWidth: 0.5)
                        .allowsHitTesting(false)
                }
        }
    }

    /// Rounded-rectangle Liquid Glass card using `AtollRadius`.
    @ViewBuilder
    func atollGlassCard(cornerRadius: CGFloat = AtollRadius.card, tint: Color? = nil, interactive: Bool = false) -> some View {
        self.atollGlass(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous), tint: tint, interactive: interactive)
    }

    /// The system glass button style on macOS 26 and later, `.bordered` before that.
    @ViewBuilder
    func atollGlassButton(prominent: Bool = false) -> some View {
        if #available(macOS 26.0, *) {
            if prominent {
                self.buttonStyle(.glassProminent)
            } else {
                self.buttonStyle(.glass)
            }
        } else {
            if prominent {
                self.buttonStyle(.borderedProminent)
            } else {
                self.buttonStyle(.bordered)
            }
        }
    }
}

@available(macOS 26.0, *)
private enum AtollGlassStyle {
    static func glass(tint: Color?, interactive: Bool) -> Glass {
        var base: Glass = .regular
        if let tint {
            base = base.tint(tint)
        }
        if interactive {
            base = base.interactive()
        }
        return base
    }
}
