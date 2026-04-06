import GlowShared
import SwiftUI

struct HeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cx = rect.midX, cy = rect.midY
        let scale = min(rect.width, rect.height) * 0.45
        for i in 0...120 {
            let t = Double(i) / 120.0 * 2 * .pi
            let x = 16 * pow(sin(t), 3)
            let y = -(13 * cos(t) - 5 * cos(2*t) - 2 * cos(3*t) - cos(4*t))
            let px = cx + CGFloat(x / 17.0) * scale
            let py = cy + CGFloat(y / 17.0) * scale
            if i == 0 { path.move(to: CGPoint(x: px, y: py)) } else { path.addLine(to: CGPoint(x: px, y: py)) }
        }
        path.closeSubpath(); return path
    }
}

struct AnimationView: View {
    @EnvironmentObject var settings: GlowSettings
    @Binding var showSettings: Bool
    var onBack: (() -> Void)? = nil
    @State private var engine = BlobEngine()
    @State private var startTime: Date? = nil
    @State private var touchPoint: CGPoint? = nil
    @State private var isSetup = false
    @State private var showControls = true
    @State private var controlsTask: Task<Void, Never>? = nil
    @State private var isExporting = false
    @State private var exportURL: URL? = nil
    @State private var showShareSheet = false
    @State private var engineError = false
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Deep space background
                LinearGradient(colors: [Color.black, Color(hex: 0x0a0a1a), Color.black], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
                
                TimelineView(.animation) { timeline in
                    let elapsed = startTime.map { timeline.date.timeIntervalSince($0) } ?? 0
                    let f = isSetup ? engine.computeFrame(at: elapsed, shape: settings.shape, speed: settings.speed.multiplier, touchPoint: touchPoint)
                        : FrameData(particles: [], phase: .freeFloat, showName: false, nameOpacity: 0, nameScale: 0, pulseWaves: [], pulseCenter: .zero, heartGlowOpacity: 0)
                    let hs = min(geo.size.width, geo.size.height) * 0.55
                    
                    ZStack {
                        // Subtle heart glow (nebula-like, behind particles)
                        if f.heartGlowOpacity > 0.01 {
                            HeartShape()
                                .fill(RadialGradient(
                                    colors: [settings.theme.primaryColor.opacity(f.heartGlowOpacity * 0.6), settings.theme.secondaryColor.opacity(f.heartGlowOpacity * 0.2), .clear],
                                    center: .center, startRadius: 0, endRadius: hs * 0.5))
                                .frame(width: hs, height: hs).blur(radius: 30).position(f.pulseCenter)
                        }
                        
                        // Pulse waves
                        ForEach(0..<f.pulseWaves.count, id: \.self) { i in
                            let w = f.pulseWaves[i]
                            HeartShape()
                                .stroke(settings.theme.primaryColor.opacity(w.opacity * 0.4), lineWidth: max(1, 4 - CGFloat(w.scale) * 0.4))
                                .frame(width: hs, height: hs).scaleEffect(w.scale).blur(radius: 4 + CGFloat(w.scale) * 2).position(f.pulseCenter)
                            HeartShape()
                                .fill(settings.theme.primaryColor.opacity(w.opacity * 0.08))
                                .frame(width: hs, height: hs).scaleEffect(w.scale).blur(radius: 15).position(f.pulseCenter)
                        }
                        
                        // PARTICLES — tiny glowing points like stardust
                        Canvas { ctx, size in
                            for p in f.particles {
                                guard p.radius > 0.3 else { continue }
                                // Outer glow
                                let glowR = p.radius * 4
                                let glowRect = CGRect(x: p.position.x - glowR, y: p.position.y - glowR, width: glowR * 2, height: glowR * 2)
                                ctx.fill(Circle().path(in: glowRect), with: .radialGradient(
                                    Gradient(stops: [
                                        .init(color: p.color.opacity(p.brightness * 0.3), location: 0),
                                        .init(color: p.color.opacity(0), location: 1)
                                    ]), center: p.position, startRadius: 0, endRadius: glowR))
                                // Core point
                                let coreR = p.radius * 1.5
                                let coreRect = CGRect(x: p.position.x - coreR, y: p.position.y - coreR, width: coreR * 2, height: coreR * 2)
                                ctx.fill(Circle().path(in: coreRect), with: .radialGradient(
                                    Gradient(stops: [
                                        .init(color: .white.opacity(p.brightness * 0.9), location: 0),
                                        .init(color: p.color.opacity(p.brightness * 0.7), location: 0.4),
                                        .init(color: p.color.opacity(0), location: 1)
                                    ]), center: p.position, startRadius: 0, endRadius: coreR))
                            }
                        }
                        .blur(radius: 1.5)
                        .drawingGroup()
                        .allowsHitTesting(false)
                        
                        // Name
                        if f.nameOpacity > 0.01 {
                            Text(settings.name)
                                .font(.system(size: 52, weight: .bold, design: .rounded)).tracking(3)
                                .foregroundStyle(LinearGradient(
                                    colors: [settings.theme.primaryColor.opacity(0.9), .white, settings.theme.secondaryColor.opacity(0.9)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                                .shadow(color: settings.theme.primaryColor.opacity(f.nameOpacity * 0.8), radius: 30)
                                .shadow(color: settings.theme.primaryColor.opacity(f.nameOpacity * 0.3), radius: 8)
                                .opacity(f.nameOpacity).scaleEffect(f.nameScale)
                        }
                    }
                }
                VStack {
                    // Top: name badge
                    HStack {
                        Spacer()
                        if !settings.name.isEmpty {
                            Text(settings.name)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.4))
                                .padding(.horizontal, 12).padding(.vertical, 5)
                                .background(Capsule().fill(.white.opacity(0.06)))
                        }
                        Spacer()
                    }
                    .padding(.top, 16)
                    .opacity(showControls ? 1 : 0)
                    .animation(.easeInOut(duration: 0.3), value: showControls)

                    Spacer()

                    // Bottom control bar
                    HStack(spacing: 16) {
                        // Back button
                        controlButton(icon: "chevron.left") { showBack() }.accessibilityLabel("Back to home")
                        Spacer()
                        // Replay
                        controlButton(icon: "arrow.counterclockwise") {
                            startTime = Date()
                        }.accessibilityLabel("Replay animation")
                        // Settings
                        controlButton(icon: "gearshape.fill") { showSettings = true }.accessibilityLabel("Settings")
                        // Share/Export
                        if isExporting {
                            ProgressView().tint(.white).scaleEffect(0.9)
                                .frame(width: 44, height: 44)
                                .background(Color.white.opacity(0.08), in: Circle())
                        } else {
                            controlButton(icon: "square.and.arrow.up") {
                                exportAnimation()
                            }.accessibilityLabel("Export and share animation")
                        }
                    }
                    .padding(.horizontal, 32).padding(.bottom, 36)
                    .padding(.vertical, 12)
                    .background(.ultraThinMaterial.opacity(0.6), in: RoundedRectangle(cornerRadius: 24))
                    .padding(.horizontal, 40).padding(.bottom, 16)
                    .opacity(showControls ? 1 : 0)
                    .animation(.easeInOut(duration: 0.35), value: showControls)
                }
            }
            .onAppear {
                if !isSetup {
                    guard !geo.size.width.isZero else { return }
                    engine.setup(size: geo.size, colors: settings.theme.blobColors, count: 1200)
                        engine.setTextTargets(name: settings.name, size: geo.size)
                    startTime = Date(); isSetup = true
                }
                // Auto-hide controls after 3s
                controlsTask?.cancel()
                controlsTask = Task {
                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                    await MainActor.run { withAnimation { showControls = false } }
                }
            }
            .onChange(of: settings.name) { _, newName in
                engine.setTextTargets(name: newName, size: engine.screenSize)
            }
            .onChange(of: settings.theme) { _, newTheme in
                engine.setup(size: engine.screenSize, colors: newTheme.blobColors, count: 1200)
                engine.setTextTargets(name: settings.name, size: engine.screenSize)
                startTime = Date()
            }
            .contentShape(Rectangle())
            .onTapGesture {
                UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                showControls = true
                controlsTask?.cancel()
                controlsTask = Task {
                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                    await MainActor.run { withAnimation { showControls = false } }
                }
            }
            .gesture(DragGesture(minimumDistance: 0).onChanged { touchPoint = $0.location }.onEnded { _ in touchPoint = nil })
        }.ignoresSafeArea()
        .sheet(isPresented: $showShareSheet) {
            if let url = exportURL {
                ShareSheet(activityItems: [url])
            }
        }
    }

    private func showBack() {
        onBack?()
    }

    @ViewBuilder
    private func controlButton(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.white.opacity(0.7))
                .frame(width: 44, height: 44)
                .background(Color.white.opacity(0.1), in: Circle())
        }
    }

    private func exportAnimation() {
        guard !isExporting else { return }
        isExporting = true
        Task {
            do {
                // Use heart shape → render as name reveal animation for sharing
                let mapping = EmojiMapper.map(settings.theme == .rose ? "❤️" : "✨")
                var config = AnimationRenderer.Config()
                config.showWatermark = false
                config.duration = 5.0
                let renderer = AnimationRenderer(mapping: mapping, config: config)
                let url = try await renderer.render { _ in }
                await MainActor.run {
                    exportURL = url
                    isExporting = false
                    showShareSheet = true
                }
            } catch {
                await MainActor.run { isExporting = false }
            }
        }
    }

    @ViewBuilder
    var shareSheetOverlay: some View {
        if let url = exportURL {
            ShareSheet(activityItems: [url])
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    func updateUIViewController(_ uvc: UIActivityViewController, context: Context) {}
}
