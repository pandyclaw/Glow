import CoreGraphics
import Foundation
#if canImport(UIKit)
import UIKit
#endif

// MARK: - TextPointGenerator
// Renders text (any language) to a multi-line bitmap and extracts
// particle positions from filled pixels for the "dots form letters" effect.

enum TextPointGenerator {

    // MARK: - Public API

    /// Generate 3D points that form the given text string.
    /// - Parameters:
    ///   - text: Any string (English, Chinese, Japanese, Arabic, etc.)
    ///   - count: Number of particles
    ///   - screenSize: The actual screen size for scaling
    static func points(for text: String, count: Int, screenSize: CGSize = CGSize(width: 390, height: 844)) -> [Point3D] {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return fallback(count: count)
        }

        // Determine canvas: square-ish, high resolution for clean edges
        let scale: CGFloat = 3.0  // render at 3x for clean edges
        let canvasW = Int(screenSize.width * scale)
        let canvasH = Int(screenSize.height * 0.6 * scale)  // 60% of screen height

        let colorSpace = CGColorSpaceCreateDeviceGray()
        guard let ctx = CGContext(
            data: nil, width: canvasW, height: canvasH,
            bitsPerComponent: 8, bytesPerRow: canvasW,
            space: colorSpace, bitmapInfo: 0
        ) else { return fallback(count: count) }

        ctx.setFillColor(gray: 0, alpha: 1)
        ctx.fill(CGRect(x: 0, y: 0, width: canvasW, height: canvasH))
        ctx.setFillColor(gray: 1, alpha: 1)

        // Auto-wrap text into lines based on canvas width
        let lines = wrapText(text, maxWidth: CGFloat(canvasW), scale: scale)
        let lineCount = lines.count
        guard lineCount > 0 else { return fallback(count: count) }

        // Dynamic font size: fills canvas, shrinks for more lines
        let maxFontPt = CGFloat(canvasH) / CGFloat(lineCount) * 0.72
        let minFontPt: CGFloat = 28 * scale
        let fontSize = max(minFontPt, min(maxFontPt, CGFloat(canvasW) / 8))

        // Use system font (supports ALL languages: CJK, Arabic, Latin, etc.)
        let font = CTFontCreateWithName(".SFUI-Bold" as CFString, fontSize, nil)
        let fallbackFont = CTFontCreateWithName("Helvetica-Bold" as CFString, fontSize, nil)
        let useFont: CTFont = font

        // Total block height
        let lineH = fontSize * 1.25
        let totalH = lineH * CGFloat(lineCount)
        let startY = (CGFloat(canvasH) - totalH) / 2 + lineH * 0.85

        // Draw each line centered
        for (i, lineText) in lines.enumerated() {
            let attrs: [NSAttributedString.Key: Any] = [
                .font: useFont,
                .foregroundColor: CGColor(gray: 1, alpha: 1)
            ]
            let attrStr = NSAttributedString(string: lineText, attributes: attrs)
            let line = CTLineCreateWithAttributedString(attrStr)
            let lineBounds = CTLineGetBoundsWithOptions(line, .useOpticalBounds)
            let lineX = max(8, (CGFloat(canvasW) - lineBounds.width) / 2 - lineBounds.origin.x)
            let lineY = CGFloat(canvasH) - startY - lineH * CGFloat(i)
            ctx.textPosition = CGPoint(x: lineX, y: lineY)
            CTLineDraw(line, ctx)
        }

        // Sample pixels
        guard let data = ctx.data else { return fallback(count: count) }
        let pixels = data.bindMemory(to: UInt8.self, capacity: canvasW * canvasH)

        var filled: [(Int, Int)] = []
        filled.reserveCapacity(canvasW * canvasH / 4)
        for y in 0..<canvasH {
            for x in 0..<canvasW {
                if pixels[y * canvasW + x] > 100 {
                    filled.append((x, y))
                }
            }
        }
        guard !filled.isEmpty else { return fallback(count: count) }

        // Sample `count` points, weighted toward dense areas for thick strokes
        var pts: [Point3D] = []
        pts.reserveCapacity(count)
        var seed = abs(text.hashValue) % 0x7fffffff

        for _ in 0..<count {
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            let (px, py) = filled[seed % filled.count]

            // Normalize: x → -1...1, y → -1...1 (flipped, centered)
            let nx = (Double(px) / Double(canvasW)) * 2.0 - 1.0
            let ny = -((Double(py) / Double(canvasH)) * 2.0 - 1.0)

            // Very small jitter to avoid grid artifacts
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            let jx = (Double(seed & 0xFFFF) / 65535.0 - 0.5) * (2.0 / Double(canvasW)) * 2
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            let jy = (Double(seed & 0xFFFF) / 65535.0 - 0.5) * (2.0 / Double(canvasH)) * 2

            // Z: small depth variation for 3D shimmer
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            let nz = (Double(seed & 0x3FF) / 1023.0 - 0.5) * 0.12

            // Scale to fit screen: x fills ~90% width, y fills based on line count
            let yScale = lineCount <= 1 ? 0.45 : (lineCount == 2 ? 0.60 : 0.78)
            pts.append(Point3D(x: (nx + jx) * 0.88, y: (ny + jy) * yScale, z: nz))
        }
        return pts
    }

    // MARK: - Text Wrapping

    private static func wrapText(_ text: String, maxWidth: CGFloat, scale: CGFloat) -> [String] {
        // Split on existing newlines first
        let rawLines = text.components(separatedBy: "\n")
        var result: [String] = []

        let testFont = CTFontCreateWithName("Helvetica-Bold" as CFString, 60 * scale / 3, nil)
        let testAttrs: [NSAttributedString.Key: Any] = [.font: testFont]

        for rawLine in rawLines {
            let lineWidth = (NSAttributedString(string: rawLine, attributes: testAttrs) as NSAttributedString)
                .size().width * scale / 1
            if lineWidth <= maxWidth * 0.92 {
                result.append(rawLine)
            } else {
                // Need to wrap — break at word boundaries (or character for CJK)
                result.append(contentsOf: breakLine(rawLine, maxWidth: maxWidth, font: testFont, attrs: testAttrs, scale: scale))
            }
        }
        return result.filter { !$0.isEmpty }.prefix(3).map { $0 }  // max 3 rows
    }

    private static func breakLine(_ line: String, maxWidth: CGFloat, font: CTFont,
                                   attrs: [NSAttributedString.Key: Any], scale: CGFloat) -> [String] {
        var lines: [String] = []
        var current = ""

        // Try word-break first (English)
        let words = line.components(separatedBy: " ")
        if words.count > 1 {
            for word in words {
                let test = current.isEmpty ? word : current + " " + word
                let w = (NSAttributedString(string: test, attributes: attrs) as NSAttributedString).size().width * scale
                if w <= maxWidth * 0.90 {
                    current = test
                } else {
                    if !current.isEmpty { lines.append(current) }
                    current = word
                }
            }
            if !current.isEmpty { lines.append(current) }
            return lines
        }

        // Character-by-character for CJK/no-space scripts
        for char in line {
            let test = current + String(char)
            let w = (NSAttributedString(string: test, attributes: attrs) as NSAttributedString).size().width * scale
            if w <= maxWidth * 0.90 {
                current = test
            } else {
                if !current.isEmpty { lines.append(current) }
                current = String(char)
            }
        }
        if !current.isEmpty { lines.append(current) }
        return lines
    }

    // MARK: - Fallback

    private static func fallback(count: Int) -> [Point3D] {
        stride(from: 0, to: count, by: 1).map { i in
            let t = Double(i) / Double(max(1, count))
            return Point3D(x: t * 2 - 1, y: 0, z: 0)
        }
    }
}
