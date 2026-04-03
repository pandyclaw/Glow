import SwiftUI

struct HeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cx = rect.midX, cy = rect.midY
        let scale = min(rect.width, rect.height) * 0.45
        let steps = 120
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2 * .pi
            let x = 16 * pow(sin(t), 3)
            let y = -(13 * cos(t) - 5 * cos(2*t) - 2 * cos(3*t) - cos(4*t))
            let px = cx + CGFloat(x / 17.0) * scale
            let py = cy + CGFloat(y / 17.0) * scale
            if i == 0 { path.move(to: CGPoint(x: px, y: py)) }
            else { path.addLine(to: CGPoint(x: px, y: py)) }
        }
        path.closeSubpath()
        return path
    }
}

struct AnimationView: View {
    @EnvironmentObject var settings: GlowSettings
    @Binding var showSettings: Bool
    @State private var engine = BlobEngine()
    @State private var startTime: Date? = nil
    @State private var touchPoint: CGPoint? = nil
    @State private var isSetup = false
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                settings.theme.gradient.ignoresSafeArea()
                TimelineView(.animation) { timeline in
                    let elapsed = startTime.map { timeline.date.timeIntervalSince($0) } ?? 0
                    let frame = isSetup
                        ? engine.computeFrame(at: elapsed, shape: settings.shape, speed: settings.speed.multiplier, touchPoint: touchPoint)
                        : FrameData(blobs: [], phase: .freeFloat, showName: false, nameOpacity: 0, nameScale: 0, heartOpacity: 0, heartScale: 1, pulseWaves: [], pulseCenter: .zero)
                    let hs = min(geo.size.width, geo.size.height) * 0.55
                    ZStack {
                        pulseLayer(frame: frame, heartSize: hs)
                        blobLayer(frame: frame)
                        heartLayer(frame: frame, heartSize: hs)
                        nameLayer(frame: frame)
                    }
                }
                settingsButton
            }
            .onAppear { setupEngine(size: geo.size) }
            .contentShape(Rectangle())
            .onTapGesture { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
            .gesture(DragGesture(minimumDistance: 0).onChanged { touchPoint = $0.location }.onEnded { _ in touchPoint = nil })
        }.ignoresSafeArea()
    }
    
    private func setupEngine(size: CGSize) {
        if !isSetup {
            engine.setup(size: size, colors: settings.theme.blobColors, count: settings.blobCount)
            startTime = Date(); isSetup = true
        }
    }
    
    @ViewBuilder
    func pulseLayer(frame: FrameData, heartSize: CGFloat) -> some View {
        ForEach(0..<frame.pulseWaves.count, id: \.self) { i in
            let wave = frame.pulseWaves[i]
            HeartShape()
                .fill(settings.theme.primaryColor.opacity(wave.opacity * 0.35))
                .frame(width: heartSize, height: heartSize)
                .scaleEffect(wave.scale)
                .blur(radius: 12 + CGFloat(wave.scale) * 4)
                .position(frame.pulseCenter)
            HeartShape()
                .stroke(settings.theme.primaryColor.opacity(wave.opacity * 0.5), lineWidth: max(1, 5 - CGFloat(wave.scale) * 0.5))
                .frame(width: heartSize, height: heartSize)
                .scaleEffect(wave.scale)
                .blur(radius: 8)
                .position(frame.pulseCenter)
        }
    }
    
    @ViewBuilder
    func blobLayer(frame: FrameData) -> some View {
        if frame.blobs.contains(where: { $0.radius > 2 }) {
            Canvas { ctx, size in
                for b in frame.blobs {
                    guard b.radius > 1 else { continue }
                    let r1 = b.radius * 2.2
                    let rect1 = CGRect(x: b.position.x-r1, y: b.position.y-r1, width: r1*2, height: r1*2)
                    ctx.fill(Circle().path(in: rect1), with: .radialGradient(
                        Gradient(stops: [
                            .init(color: b.color.opacity(0.4), location: 0),
                            .init(color: b.color.opacity(0.1), location: 0.5),
                            .init(color: b.color.opacity(0), location: 1),
                        ]), center: b.position, startRadius: 0, endRadius: r1))
                    let r2 = b.radius * 1.4
                    let rect2 = CGRect(x: b.position.x-r2, y: b.position.y-r2, width: r2*2, height: r2*2)
                    ctx.fill(Circle().path(in: rect2), with: .radialGradient(
                        Gradient(stops: [
                            .init(color: b.color.opacity(0.85), location: 0),
                            .init(color: b.color.opacity(0.5), location: 0.6),
                            .init(color: b.color.opacity(0), location: 1),
                        ]), center: b.position, startRadius: 0, endRadius: r2))
                }
            }
            .blur(radius: 22).contrast(1.7).brightness(0.06).drawingGroup().allowsHitTesting(false)
        }
    }
    
    @ViewBuilder
    func heartLayer(frame: FrameData, heartSize: CGFloat) -> some View {
        if frame.heartOpacity > 0.01 {
            HeartShape()
                .fill(settings.theme.primaryColor.opacity(frame.heartOpacity * 0.4))
                .frame(width: heartSize * 1.15, height: heartSize * 1.15)
                .scaleEffect(frame.heartScale).blur(radius: 30)
                .position(frame.pulseCenter)
            HeartShape()
                .fill(LinearGradient(
                    colors: [settings.theme.primaryColor.opacity(frame.heartOpacity), settings.theme.secondaryColor.opacity(frame.heartOpacity * 0.8)],
                    startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: heartSize, height: heartSize)
                .scaleEffect(frame.heartScale).blur(radius: 8)
                .position(frame.pulseCenter)
            HeartShape()
                .fill(RadialGradient(colors: [.white.opacity(frame.heartOpacity * 0.2), .clear],
                    center: UnitPoint(x: 0.35, y: 0.35), startRadius: 0, endRadius: heartSize * 0.4))
                .frame(width: heartSize, height: heartSize)
                .scaleEffect(frame.heartScale)
                .position(frame.pulseCenter)
        }
    }
    
    @ViewBuilder
    func nameLayer(frame: FrameData) -> some View {
        if frame.nameOpacity > 0.01 {
            Text(settings.name)
                .font(.system(size: 56, weight: .bold, design: .rounded)).tracking(2)
                .foregroundStyle(LinearGradient(colors: [settings.theme.primaryColor, .white, settings.theme.secondaryColor], startPoint: .topLeading, endPoint: .bottomTrailing))
                .shadow(color: settings.theme.primaryColor.opacity(0.9 * frame.nameOpacity), radius: 35)
                .shadow(color: settings.theme.primaryColor.opacity(0.4 * frame.nameOpacity), radius: 12)
                .opacity(frame.nameOpacity).scaleEffect(frame.nameScale)
        }
    }
    
    var settingsButton: some View {
        VStack {
            HStack {
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape.fill").font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white.opacity(0.7)).frame(width: 40, height: 40)
                        .background(.ultraThinMaterial, in: Circle())
                }
                Spacer()
            }.padding(.horizontal, 20).padding(.top, 12)
            Spacer()
        }
    }
}
