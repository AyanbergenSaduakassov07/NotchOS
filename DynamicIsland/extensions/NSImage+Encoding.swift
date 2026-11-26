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

// `tiffRepresentation` allocates an uncompressed copy of every representation;
// on each artwork change that produced the memory spikes in upstream #866.
extension NSImage {
    private static let fingerprintSide = 64

    var cgImageRepresentation: CGImage? {
        cgImage(forProposedRect: nil, context: nil, hints: nil)
    }

    func pngDataViaCGImage() -> Data? {
        guard let cgImage = cgImageRepresentation else { return nil }
        return NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:])
    }

    /// In-process identity of the pixels: hashes a 64×64 downsample plus the point size.
    func contentFingerprint() -> String? {
        guard let cgImage = cgImageRepresentation else { return nil }
        let side = Self.fingerprintSide
        guard let context = CGContext(
            data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.interpolationQuality = .medium
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: side, height: side))
        guard let pixels = context.data else { return nil }

        var hasher = Hasher()
        hasher.combine(bytes: UnsafeRawBufferPointer(start: pixels, count: side * side * 4))
        hasher.combine(Int(size.width.rounded()))
        hasher.combine(Int(size.height.rounded()))
        return String(hasher.finalize())
    }
}
