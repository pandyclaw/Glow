import AVFoundation
import CoreGraphics
import SwiftUI

// MARK: - AnimationRenderer
// Renders particle animation to .mp4 for MSSticker
// Uses offscreen CGContext -> AVAssetWriter pipeline

public class AnimationRenderer {

    public struct Config {
        public var size: CGSize = CGSize(width: 512, height: 512)
        public var duration: Double = 4.0  // seconds
        public var fps: Int = 30
        public var particleCount: Int = 600
        public var backgroundColor: CGColor = CGColor(red: 0, green: 0, blue: 0, alpha: 1)
        public var showWatermark: Bool = true

        public init() {}
    }

    private var config: Config
    private var mapping: EmojiMapping

    public init(mapping: EmojiMapping, config: Config = Config()) {
        self.mapping = mapping
        self.config = config
        self.config.particleCount = mapping.animationHints.particleDensity
    }

    // MARK: - Render to URL

    public func render(progress: @escaping (Double) -> Void) async throws -> URL {
        let tempDir = FileManager.default.temporaryDirectory
        let outputURL = tempDir.appendingPathComponent("glow_\(UUID().uuidString).mp4")
        try? FileManager.default.removeItem(at: outputURL)

        let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
        let settings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: Int(config.size.width),
            AVVideoHeightKey: Int(config.size.height),
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 2_000_000,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
            ]
        ]
        let writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: writerInput,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
                kCVPixelBufferWidthKey as String: Int(config.size.width),
                kCVPixelBufferHeightKey as String: Int(config.size.height)
            ]
        )
        writer.add(writerInput)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        // Generate shape points
        let points = ShapeLibrary.points(for: mapping.shape, count: config.particleCount)
        let totalFrames = Int(config.duration * Double(config.fps))

        for frame in 0..<totalFrames {
            while !writerInput.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 10_000_000) // 10ms
            }
            let time = Double(frame) / Double(config.fps)
            let pixelBuffer = try renderFrame(
                points: points, time: time,
                rotationSpeed: mapping.animationHints.rotationSpeed,
                turbulence: mapping.animationHints.turbulence,
                riseVelocity: mapping.animationHints.riseVelocity,
                palette: mapping.palette
            )
            let pts = CMTime(value: Int64(frame), timescale: Int32(config.fps))
            adaptor.append(pixelBuffer, withPresentationTime: pts)
            progress(Double(frame + 1) / Double(totalFrames))
        }

        writerInput.markAsFinished()
        await writer.finishWriting()

        guard writer.status == .completed else {
            throw RendererError.writeFailed(writer.error?.localizedDescription ?? "Unknown")
        }
        return outputURL
    }

    // MARK: - Single Frame

    private func renderFrame(points: [Point3D], time: Double,
                             rotationSpeed: Double, turbulence: Double,
                             riseVelocity: Double,
                             palette: EmojiColorPalette) throws -> CVPixelBuffer {
        let w = Int(config.size.width), h = Int(config.size.height)
        var pixelBuffer: CVPixelBuffer?
        CVPixelBufferCreate(kCFAllocatorDefault, w, h, kCVPixelFormatType_32ARGB, nil, &pixelBuffer)
        guard let buffer = pixelBuffer else { throw RendererError.bufferCreationFailed }

        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }

        guard let baseAddress = CVPixelBufferGetBaseAddress(buffer) else {
            throw RendererError.bufferCreationFailed
        }
        let bytesPerRow = CVPixelBufferGetBytesPerRow(buffer)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(data: baseAddress, width: w, height: h,
                                  bitsPerComponent: 8, bytesPerRow: bytesPerRow,
                                  space: colorSpace,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue) else {
            throw RendererError.contextCreationFailed
        }

        // Background
        ctx.setFillColor(config.backgroundColor)
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))

        let cx = Double(w) / 2, cy = Double(h) / 2
        let scale = Double(min(w, h)) * 0.35
        let angle = time * rotationSpeed

        // 3D rotation (Y-axis spin)
        let cosA = cos(angle), sinA = sin(angle)

        // Sort by Z for proper depth ordering
        let rotated = points.map { p -> (x: Double, y: Double, z: Double) in
            let rx = p.x * cosA - p.z * sinA
            let rz = p.x * sinA + p.z * cosA
            var ry = p.y
            // Apply rise velocity
            if riseVelocity != 0 {
                ry += sin(time * 2 + p.x * 3) * riseVelocity * time.truncatingRemainder(dividingBy: 3)
            }
            // Apply turbulence
            let tx = turbulence > 0 ? sin(time * 3 + p.y * 5) * turbulence * 0.05 : 0
            let ty = turbulence > 0 ? cos(time * 2.5 + p.x * 4) * turbulence * 0.05 : 0
            return (x: rx + tx, y: ry + ty, z: rz)
        }.sorted { $0.z < $1.z }

        for p in rotated {
            let depth = (p.z + 1.5) / 3.0  // normalize 0-1
            let screenX = cx + p.x * scale
            let screenY = cy + p.y * scale
            let radius = 2.0 + depth * 3.0
            let alpha = 0.4 + depth * 0.6

            // Color based on depth (primary → secondary gradient)
            let r = lerp(secondaryR, primaryR, depth)
            let g = lerp(secondaryG, primaryG, depth)
            let b = lerp(secondaryB, primaryB, depth)
            ctx.setFillColor(CGColor(red: r, green: g, blue: b, alpha: alpha))
            ctx.fillEllipse(in: CGRect(x: screenX - radius, y: screenY - radius,
                                       width: radius * 2, height: radius * 2))
        }

        // Watermark
        if config.showWatermark {
            let attrs: [NSAttributedString.Key: Any] = [
                .font: CGFont("Helvetica" as CFString)!,
                .foregroundColor: CGColor(red: 1, green: 1, blue: 1, alpha: 0.15)
            ]
            let text = "Glow" as NSString
            ctx.saveGState()
            ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
            ctx.setTextDrawingMode(.fill)
            ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.15))
            // Simple approach: position text at bottom-right
            let fontSize: CGFloat = 12
            ctx.setFont(CGFont("Helvetica" as CFString)!)
            ctx.setFontSize(fontSize)
            ctx.showText(at: CGPoint(x: w - 40, y: h - 10), text: "Glow")
            ctx.restoreGState()
        }

        return buffer
    }

    // MARK: - Color helpers

    private lazy var primaryR: CGFloat = {
        colorComponents(mapping.palette.primary).r
    }()
    private lazy var primaryG: CGFloat = {
        colorComponents(mapping.palette.primary).g
    }()
    private lazy var primaryB: CGFloat = {
        colorComponents(mapping.palette.primary).b
    }()
    private lazy var secondaryR: CGFloat = {
        colorComponents(mapping.palette.secondary).r
    }()
    private lazy var secondaryG: CGFloat = {
        colorComponents(mapping.palette.secondary).g
    }()
    private lazy var secondaryB: CGFloat = {
        colorComponents(mapping.palette.secondary).b
    }()

    private func colorComponents(_ color: Color) -> (r: CGFloat, g: CGFloat, b: CGFloat) {
        let uiColor = UIColor(color)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (r, g, b)
    }

    private func lerp(_ a: CGFloat, _ b: CGFloat, _ t: Double) -> CGFloat {
        a + (b - a) * CGFloat(t)
    }

    // MARK: - Errors
    public enum RendererError: Error {
        case bufferCreationFailed
        case contextCreationFailed
        case writeFailed(String)
    }
}

extension CGContext {
    func showText(at point: CGPoint, text: String) {
        textPosition = point
        let bytes = Array(text.utf8)
        bytes.withUnsafeBufferPointer { buf in
            showGlyphs(buf.baseAddress!.withMemoryRebound(to: CGGlyph.self, capacity: buf.count) { $0 }, count: buf.count)
        }
    }
}
