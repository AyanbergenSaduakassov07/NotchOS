import AppKit
import XCTest
@testable import Atoll

final class NSImageEncodingTests: XCTestCase {
    private func solidImage(_ color: NSColor, size: Int = 300) -> NSImage {
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        color.setFill()
        NSRect(x: 0, y: 0, width: size, height: size).fill()
        NSGraphicsContext.restoreGraphicsState()
        let image = NSImage(size: NSSize(width: size, height: size))
        image.addRepresentation(rep)
        return image
    }

    func test_fingerprint_is_stable_for_identical_pixels() {
        XCTAssertNotNil(solidImage(.red).contentFingerprint())
        XCTAssertEqual(solidImage(.red).contentFingerprint(), solidImage(.red).contentFingerprint())
    }

    func test_fingerprint_differs_for_different_pixels() {
        XCTAssertNotEqual(solidImage(.red).contentFingerprint(), solidImage(.blue).contentFingerprint())
    }

    func test_png_round_trips_pixel_size() throws {
        let data = try XCTUnwrap(solidImage(.green, size: 120).pngDataViaCGImage())
        let decoded = try XCTUnwrap(NSBitmapImageRep(data: data))
        XCTAssertEqual(decoded.pixelsWide, 120)
        XCTAssertEqual(decoded.pixelsHigh, 120)
    }
}
