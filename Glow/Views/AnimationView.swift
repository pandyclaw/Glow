import SwiftUI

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
                TimelineView(.animation) { context in
                    AnimationCanvas(engine: engine, startTime: startTime, settings: settings, touchPoint: touchPoint, isSetup: isSetup)
                }
                VStack {
                    HStack {
                        Button { showSettings = true } label: {
                            Image(systemName: "gearshape.fill").font(.system(size: 20)).foregroundColor(.white.opacity(0.6)).frame(width: 44, height: 44).background(.ultraThinMaterial, in: Circle())
                        }
                        Spacer()
                    }.padding(.horizontal, 20).padding(.top, 8)
                    Spacer()
                }
            }
            .onAppear {
                if !isSetup {
                    engine.setup(size: geo.size, colors: settings.theme.blobColors, count: settings.blobCount)
                    startTime = Date(); isSetup = true
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
            .gesture(DragGesture(minimumDistance: 0).onChanged { touchPoint = $0.location }.onEnded { _ in touchPoint = nil })
        }.ignoresSafeArea()
    }
}

struct AnimationCanvas: View {
    let engine: BlobEngine
    let startTime: Date?
    let settings: GlowSettings
    let touchPoint: CGPoint?
    let isSetup: Bool
    
    var body: some View {
        let elapsed = startTime.map { Date().timeIntervalSince($0) } ?? 0
        let frame = isSetup ? engine.computeFrame(at: elapsed, shape: settings.shape, speed: settings.speed.multiplier, touchPoint: touchPoint) : FrameData(blobs: [], phase: .freeFloat, showName: false, nameOpacity: 0, nameScale: 0.5, pulseProgress: 0, pulseCenter: .zero)
        
        ZStack {
            // Shape-preserving pulse ring (ghost blobs expanding outward)
            if frame.pulseProgress > 0 {
                let fadeOut = 1 - frame.pulseProgress
                let scale = 1 + frame.pulseProgress * 1.5
                ForEach(0..<frame.blobs.count, id: \.self) { i in
                    let b = frame.blobs[i]
                    let dx = b.position.x - frame.pulseCenter.x
                    let dy = b.position.y - frame.pulseCenter.y
                    let px = frame.pulseCenter.x + dx * CGFloat(scale)
                    let py = frame.pulseCenter.y + dy * CGFloat(scale)
                    Circle()
                        .fill(b.color.opacity(0.5 * fadeOut))
                        .frame(width: b.radius * 2.5, height: b.radius * 2.5)
                        .blur(radius: 20 + CGFloat(frame.pulseProgress) * 15)
                        .position(x: px, y: py)
                }
            }
            
            // Outer glow
            ForEach(0..<frame.blobs.count, id: \.self) { i in
                let b = frame.blobs[i]
                Circle().fill(b.color.opacity(0.25)).frame(width: b.radius*4, height: b.radius*4).blur(radius: 35).position(b.position)
            }
            // Main blob
            ForEach(0..<frame.blobs.count, id: \.self) { i in
                let b = frame.blobs[i]
                Circle().fill(RadialGradient(colors: [b.color.opacity(0.95), b.color.opacity(0.5), b.color.opacity(0)], center: .center, startRadius: 0, endRadius: b.radius*1.5)).frame(width: b.radius*3, height: b.radius*3).blur(radius: 25).position(b.position)
            }
            // Core
            ForEach(0..<frame.blobs.count, id: \.self) { i in
                let b = frame.blobs[i]
                Circle().fill(b.color.opacity(0.8)).frame(width: b.radius*1.8, height: b.radius*1.8).blur(radius: 8).position(b.position)
            }
            // Glass highlight
            ForEach(0..<frame.blobs.count, id: \.self) { i in
                let b = frame.blobs[i]
                Ellipse().fill(Color.white.opacity(0.12)).frame(width: b.radius*0.9, height: b.radius*0.5).position(x: b.position.x - b.radius*0.2, y: b.position.y - b.radius*0.2).blur(radius: 3)
            }
            // Name
            if frame.showName {
                Text(settings.name).font(.system(size: 54, weight: .bold, design: .rounded)).tracking(1)
                    .foregroundStyle(LinearGradient(colors: [settings.theme.primaryColor, .white, settings.theme.secondaryColor], startPoint: .leading, endPoint: .trailing))
                    .shadow(color: settings.theme.primaryColor.opacity(0.9), radius: 40)
                    .shadow(color: settings.theme.primaryColor.opacity(0.4), radius: 15)
                    .opacity(frame.nameOpacity).scaleEffect(frame.nameScale)
            }
        }.brightness(0.05)
    }
}
