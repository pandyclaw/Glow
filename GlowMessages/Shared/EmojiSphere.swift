import UIKit
import CoreGraphics

// MARK: - EmojiSphere
// Renders an emoji to a bitmap, then maps pixel colors onto sphere surface particles.
// Each particle gets its color from the corresponding emoji pixel at that position.

enum EmojiSphere {

    struct ColoredPoint {
        var x, y, z: Double
        var r, g, b, a: Double
    }

    /// Render `count` colored sphere particles from an emoji string.
    static func points(for emoji: String, count: Int) -> [ColoredPoint] {
        let size: CGFloat = 128
        guard let image = renderEmoji(emoji, size: size),
              let pixelData = extractPixels(from: image, size: Int(size)) else {
            return fallback(count: count, emoji: emoji)
        }
        return sampleSphere(count: count, pixels: pixelData, imageSize: Int(size))
    }

    // MARK: - Emoji Rendering

    private static func renderEmoji(_ emoji: String, size: CGFloat) -> UIImage? {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        return renderer.image { ctx in
            // Black background
            UIColor.black.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
            // Draw emoji centered
            let font = UIFont.systemFont(ofSize: size * 0.85)
            let attrs: [NSAttributedString.Key: Any] = [.font: font]
            let str = NSAttributedString(string: emoji, attributes: attrs)
            let bounds = str.boundingRect(with: CGSize(width: size, height: size),
                                           options: [], context: nil)
            let origin = CGPoint(x: (size - bounds.width) / 2,
                                  y: (size - bounds.height) / 2)
            str.draw(at: origin)
        }
    }

    private static func extractPixels(from image: UIImage, size: Int) -> [UInt8]? {
        guard let cgImage = image.cgImage else { return nil }
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        var pixels = [UInt8](repeating: 0, count: size * size * 4)
        guard let ctx = CGContext(data: &pixels, width: size, height: size,
                                  bitsPerComponent: 8, bytesPerRow: size * 4,
                                  space: colorSpace,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return nil
        }
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: size, height: size))
        return pixels
    }

    // MARK: - Sphere Sampling

    private static func sampleSphere(count: Int, pixels: [UInt8], imageSize: Int) -> [ColoredPoint] {
        var pts: [ColoredPoint] = []
        pts.reserveCapacity(count)
        var seed = 42

        func rng() -> Double {
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            return Double(seed) / Double(0x7fffffff)
        }

        for _ in 0..<count {
            // Uniform sphere surface sample
            let theta = rng() * 2 * .pi     // longitude
            let phi   = acos(2 * rng() - 1) // latitude (uniform)

            let x = sin(phi) * cos(theta)
            let y = sin(phi) * sin(theta)
            let z = cos(phi)

            // Map sphere surface position to emoji pixel
            // longitude → x in image, latitude → y in image
            let u = (theta / (2 * .pi))                // 0..1
            let v = (phi / .pi)                          // 0..1

            let px = min(imageSize - 1, Int(u * Double(imageSize)))
            let py = min(imageSize - 1, Int(v * Double(imageSize)))
            let idx = (py * imageSize + px) * 4

            let r = Double(pixels[idx])     / 255.0
            let g = Double(pixels[idx + 1]) / 255.0
            let b = Double(pixels[idx + 2]) / 255.0
            let a = Double(pixels[idx + 3]) / 255.0

            // Boost dark pixels — even black areas should have some color
            // Use the dominant emoji color for dark regions
            let brightness = r * 0.3 + g * 0.59 + b * 0.11
            let boostedR = brightness < 0.1 ? r + 0.1 : r
            let boostedG = brightness < 0.1 ? g + 0.1 : g
            let boostedB = brightness < 0.1 ? b + 0.1 : b

            pts.append(ColoredPoint(x: x, y: y, z: z,
                                    r: boostedR, g: boostedG, b: boostedB, a: max(0.5, a)))
        }
        return pts
    }

    // MARK: - Fallback

    private static func fallback(count: Int, emoji: String) -> [ColoredPoint] {
        var seed = emoji.hashValue & 0x7fffffff
        func rng() -> Double {
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            return Double(seed) / Double(0x7fffffff)
        }
        return (0..<count).map { _ in
            let theta = rng() * 2 * .pi
            let phi = acos(2 * rng() - 1)
            return ColoredPoint(x: sin(phi)*cos(theta), y: sin(phi)*sin(theta), z: cos(phi),
                                r: rng(), g: rng(), b: rng(), a: 1)
        }
    }
}
