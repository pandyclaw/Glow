import CoreGraphics
import Foundation
#if canImport(UIKit)
import UIKit
#endif

// MARK: - TextPointGenerator
// Renders a string into a bitmap and extracts particle positions
// from the filled pixels. This enables "dots forming letters" effect.

public enum TextPointGenerator {

    /// Generate 2D points that form the given text string
    /// - Parameters:
    ///   - text: The string to render
    ///   - count: Number of points to generate
    ///   - canvasSize: The size of the rendering canvas (normalized -1...1 output)
    /// - Returns: Array of Point3D with z near 0 (flat text)
    public static func points(for text: String, count: Int, canvasSize: CGSize = CGSize(width: 512, height: 128)) -> [Point3D] {
        let w = Int(canvasSize.width)
        let h = Int(canvasSize.height)

        // Render text to bitmap
        let colorSpace = CGColorSpaceCreateDeviceGray()
        guard let ctx = CGContext(
            data: nil, width: w, height: h,
            bitsPerComponent: 8, bytesPerRow: w,
            space: colorSpace, bitmapInfo: 0
        ) else { return fallbackPoints(count: count) }

        // Clear to black
        ctx.setFillColor(gray: 0, alpha: 1)
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))

        // Draw text in white
        ctx.setFillColor(gray: 1, alpha: 1)

        // Calculate font size to fit
        let fontSize = min(CGFloat(h) * 0.75, CGFloat(w) / max(1, CGFloat(text.count)) * 1.6)
        let font = CTFontCreateWithName("Helvetica-Bold" as CFString, fontSize, nil)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: CGColor(gray: 1, alpha: 1)
        ]
        let attrStr = NSAttributedString(string: text, attributes: attrs)
        let line = CTLineCreateWithAttributedString(attrStr)
        let bounds = CTLineGetBoundsWithOptions(line, .useOpticalBounds)

        // Center the text
        let tx = (CGFloat(w) - bounds.width) / 2 - bounds.origin.x
        let ty = (CGFloat(h) - bounds.height) / 2 - bounds.origin.y
        ctx.textPosition = CGPoint(x: tx, y: ty)
        CTLineDraw(line, ctx)

        // Read pixel data
        guard let data = ctx.data else { return fallbackPoints(count: count) }
        let pixels = data.bindMemory(to: UInt8.self, capacity: w * h)

        // Collect all filled pixel coordinates
        var filledPixels: [(Int, Int)] = []
        for y in 0..<h {
            for x in 0..<w {
                if pixels[y * w + x] > 128 {
                    filledPixels.append((x, y))
                }
            }
        }

        guard !filledPixels.isEmpty else { return fallbackPoints(count: count) }

        // Sample 'count' points from filled pixels
        var pts: [Point3D] = []
        var seed = text.hashValue & 0x7fffffff
        for _ in 0..<count {
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            let idx = seed % filledPixels.count
            let (px, py) = filledPixels[idx]

            // Normalize to -1...1 range
            let nx = (Double(px) / Double(w)) * 2.0 - 1.0
            let ny = -((Double(py) / Double(h)) * 2.0 - 1.0) // flip Y

            // Small random z for 3D depth
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            let nz = (Double(seed) / Double(0x7fffffff) - 0.5) * 0.15

            // Small jitter for organic feel
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            let jx = (Double(seed) / Double(0x7fffffff) - 0.5) * 0.008
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            let jy = (Double(seed) / Double(0x7fffffff) - 0.5) * 0.008

            pts.append(Point3D(x: (nx + jx) * 0.85, y: (ny + jy) * 0.35, z: nz))
        }
        return pts
    }

    /// Fallback: distribute points in a line if text rendering fails
    private static func fallbackPoints(count: Int) -> [Point3D] {
        (0..<count).map { i in
            let t = Double(i) / Double(count)
            return Point3D(x: t * 2 - 1, y: 0, z: 0)
        }
    }
}
