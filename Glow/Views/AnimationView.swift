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
                
                TimelineView(.animation) { timeline in
                    let elapsed = startTime.map { timeline.date.timeIntervalSince($0) } ?? 0
                    let frame = isSetup
                        ? engine.computeFrame(at: elapsed, shape: settings.shape, speed: settings.speed.multiplier, touchPoint: touchPoint)
                        : FrameData(blobs: [], phase: .freeFloat, showName: false, nameOpacity: 0, nameScale: 0.5, pulseRings: [], pulseCenter: .zero)
                    
                    ZStack {
                        // Pulse rings (continuous ocean waves)
                        ForEach(0..<frame.pulseRings.count, id: \.self) { i in
                            let ring = frame.pulseRings[i]
                            Circle()
                                .stroke(ring.color.opacity(ring.opacity * 0.7), lineWidth: 3)
                                .frame(width: ring.radius * 2, height: ring.radius * 2)
                                .position(frame.pulseCenter)
                                .blur(radius: 8)
                            
                            Circle()
                                .fill(ring.color.opacity(ring.opacity * 0.15))
                                .frame(width: ring.radius * 2, height: ring.radius * 2)
                                .position(frame.pulseCenter)
                                .blur(radius: 20)
                        }
                        
                        // Metaball blobs (pure)
                        Canvas { ctx, size in
                            for b in frame.blobs {
                                // Outer glow
                                let r1 = b.radius * 2.2
                                let rect1 = CGRect(x: b.position.x-r1, y: b.position.y-r1, width: r1*2, height: r1*2)
                                ctx.fill(Circle().path(in: rect1), with: .radialGradient(
                                    Gradient(stops: [
                                        .init(color: b.color.opacity(0.4), location: 0),
                                        .init(color: b.color.opacity(0.1), location: 0.5),
                                        .init(color: b.color.opacity(0), location: 1),
                                    ]),
                                    center: b.position, startRadius: 0, endRadius: r1))
                                
                                // Main
                                let r2 = b.radius * 1.4
                                let rect2 = CGRect(x: b.position.x-r2, y: b.position.y-r2, width: r2*2, height: r2*2)
                                ctx.fill(Circle().path(in: rect2), with: .radialGradient(
                                    Gradient(stops: [
                                        .init(color: b.color.opacity(0.85), location: 0),
                                        .init(color: b.color.opacity(0.5), location: 0.6),
                                        .init(color: b.color.opacity(0), location: 1),
                                    ]),
                                    center: b.position, startRadius: 0, endRadius: r2))
                            }
                        }
                        .blur(radius: 22)
                        .contrast(1.7)
                        .brightness(0.06)
                        .drawingGroup()
                        .allowsHitTesting(false)
                        
                        // Name (emerges as blobs vanish)
                        if frame.nameOpacity > 0.01 {
                            Text(settings.name)
                                .font(.system(size: 56, weight: .bold, design: .rounded))
                                .tracking(2)
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [settings.theme.primaryColor, .white, settings.theme.secondaryColor],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .shadow(color: settings.theme.primaryColor.opacity(0.9 * frame.nameOpacity), radius: 35)
                                .shadow(color: settings.theme.primaryColor.opacity(0.4 * frame.nameOpacity), radius: 12)
                                .opacity(frame.nameOpacity)
                                .scaleEffect(frame.nameScale)
                        }
                    }
                }
                
                VStack {
                    HStack {
                        Button { showSettings = true } label: {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 18, weight: .medium))
                                .foregroundColor(.white.opacity(0.7))
                                .frame(width: 40, height: 40)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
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
            .onTapGesture { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
            .gesture(DragGesture(minimumDistance: 0).onChanged { touchPoint = $0.location }.onEnded { _ in touchPoint = nil })
        }.ignoresSafeArea()
    }
}
