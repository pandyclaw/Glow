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
        let canvasH = Int(screenSize.height * 0.55 * scale)  // 55% of screen height (letter zone)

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

        // Dynamic font size: size to fill canvas width for the longest line
        // Binary search for best font size that fits the canvas
        let maxFontPt = CGFloat(canvasH) / CGFloat(lineCount) * 0.72  // cap height per line
        let minFontPt: CGFloat = 20 * scale

        var lo: CGFloat = minFontPt, hi: CGFloat = maxFontPt
        let testAttrsForSize = { (sz: CGFloat) -> [NSAttributedString.Key: Any] in
            let f = CTFontCreateWithName("Helvetica-Bold" as CFString, sz, nil)
            return [NSAttributedString.Key.font: f]
        }
        // Find the font size where the LONGEST line fills ~90% of canvas width
        let longestLine = lines.max(by: { a, b in
            let aWidth = (NSAttributedString(string: a, attributes: testAttrsForSize(50)) as NSAttributedString).size().width
            let bWidth = (NSAttributedString(string: b, attributes: testAttrsForSize(50)) as NSAttributedString).size().width
            return aWidth < bWidth
        }) ?? lines[0]
        for _ in 0..<12 {
            let mid = (lo + hi) / 2
            let testW = (NSAttributedString(string: longestLine, attributes: testAttrsForSize(mid)) as NSAttributedString).size().width
            if testW < CGFloat(canvasW) * 0.88 { lo = mid } else { hi = mid }
        }
        let fontSize = min(lo, maxFontPt)

        // Use system font — cascade through options for language support
        // Try SF UI Bold first, fall back to Helvetica Neue Bold for reliability
        var useFont: CTFont = CTFontCreateWithName("Helvetica-Bold" as CFString, fontSize, nil)
        let sfFont = CTFontCreateWithName(".AppleSystemUIFontBold" as CFString, fontSize, nil)
        let sfName = CTFontCopyPostScriptName(sfFont) as String
        if !sfName.contains("LastResort") && !sfName.isEmpty {
            useFont = sfFont
        }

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
            let ny = (Double(py) / Double(canvasH)) * 2.0 - 1.0  // screen y: top=-1, bottom=+1

            // Very small jitter to avoid grid artifacts
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            let jx = (Double(seed & 0xFFFF) / 65535.0 - 0.5) * (2.0 / Double(canvasW)) * 2
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            let jy = (Double(seed & 0xFFFF) / 65535.0 - 0.5) * (2.0 / Double(canvasH)) * 2

            // Z: small depth variation for 3D shimmer
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            let nz = (Double(seed & 0x3FF) / 1023.0 - 0.5) * 0.12

            // Scale to fit screen: x fills ~90% width, y fills based on line count
            let yScale = lineCount <= 1 ? 0.90 : (lineCount == 2 ? 0.85 : 0.78)
            pts.append(Point3D(x: (nx + jx) * 0.96, y: (ny + jy) * yScale, z: nz))
        }
        return pts
    }

    // MARK: - Text Wrapping

    private static func wrapText(_ text: String, maxWidth: CGFloat, scale: CGFloat) -> [String] {
        let rawLines = text.components(separatedBy: "\n")
        var result: [String] = []
        let testFont = CTFontCreateWithName("Helvetica-Bold" as CFString, 60 * scale / 3, nil)
        let testAttrs: [NSAttributedString.Key: Any] = [.font: testFont]

        for rawLine in rawLines {
            let words = rawLine.components(separatedBy: " ").filter { !$0.isEmpty }
            let isSingleWord = words.count <= 1

            if isSingleWord {
                // Single word (or CJK): never split mid-word.
                // Just return as-is; font will shrink to fit in the canvas.
                result.append(rawLine)
            } else {
                // Multi-word: wrap at spaces only
                var current = ""
                for word in words {
                    let test = current.isEmpty ? word : current + " " + word
                    let w = (NSAttributedString(string: test, attributes: testAttrs) as NSAttributedString)
                        .size().width * scale
                    if w <= maxWidth * 0.90 {
                        current = test
                    } else {
                        if !current.isEmpty { result.append(current) }
                        current = word
                    }
                }
                if !current.isEmpty { result.append(current) }
            }
        }

        return result.filter { !$0.isEmpty }.prefix(3).map { $0 }
    }

    // MARK: - Fallback

    private static func fallback(count: Int) -> [Point3D] {
        stride(from: 0, to: count, by: 1).map { i in
            let t = Double(i) / Double(max(1, count))
            return Point3D(x: t * 2 - 1, y: 0, z: 0)
        }
    }
}
