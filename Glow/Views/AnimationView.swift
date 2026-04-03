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
                    let frame = isSetup ? engine.computeFrame(at: elapsed, shape: settings.shape, speed: settings.speed.multiplier, touchPoint: touchPoint) : FrameData(blobs: [], phase: .freeFloat, showName: false, nameOpacity: 0, nameScale: 0.5, pulseProgress: 0, pulseCenter: .zero)
                    
                    Canvas { ctx, size in
                        // Pulse ghost blobs
                        if frame.pulseProgress > 0 {
                            let fadeOut = 1 - frame.pulseProgress
                            let scale = 1 + frame.pulseProgress * 1.5
                            for b in frame.blobs {
                                let dx = b.position.x - frame.pulseCenter.x
                                let dy = b.position.y - frame.pulseCenter.y
                                let px = frame.pulseCenter.x + dx * CGFloat(scale)
                                let py = frame.pulseCenter.y + dy * CGFloat(scale)
                                let r = b.radius * 1.5
                                let rect = CGRect(x: px - r, y: py - r, width: r*2, height: r*2)
                                ctx.fill(Circle().path(in: rect), with: .color(b.color.opacity(0.3 * fadeOut)))
                            }
                        }
                        
                        // Outer glow
                        for b in frame.blobs {
                            let r = b.radius * 2.0
                            let rect = CGRect(x: b.position.x - r, y: b.position.y - r, width: r*2, height: r*2)
                            let grad = Gradient(stops: [
                                .init(color: b.color.opacity(0.35), location: 0),
                                .init(color: b.color.opacity(0.1), location: 0.6),
                                .init(color: b.color.opacity(0), location: 1),
                            ])
                            ctx.fill(Circle().path(in: rect), with: .radialGradient(grad, center: b.position, startRadius: 0, endRadius: r))
                        }
                        
                        // Main blob
                        for b in frame.blobs {
                            let r = b.radius * 1.3
                            let rect = CGRect(x: b.position.x - r, y: b.position.y - r, width: r*2, height: r*2)
                            let grad = Gradient(stops: [
                                .init(color: b.color.opacity(0.9), location: 0),
                                .init(color: b.color.opacity(0.6), location: 0.5),
                                .init(color: b.color.opacity(0), location: 1),
                            ])
                            ctx.fill(Circle().path(in: rect), with: .radialGradient(grad, center: b.position, startRadius: 0, endRadius: r))
                        }
                        
                        // Core highlight
                        for b in frame.blobs {
                            let r = b.radius * 0.6
                            let rect = CGRect(x: b.position.x - r, y: b.position.y - r, width: r*2, height: r*2)
                            ctx.fill(Circle().path(in: rect), with: .color(.white.opacity(0.12)))
                        }
                    }
                    .blur(radius: 20)
                    .contrast(1.8)
                    .brightness(0.05)
                    .drawingGroup()
                    .allowsHitTesting(false)
                    
                    // Name overlay (outside Canvas for text quality)
                    if frame.showName {
                        Text(settings.name)
                            .font(.system(size: 54, weight: .bold, design: .rounded))
                            .tracking(1)
                            .foregroundStyle(LinearGradient(colors: [settings.theme.primaryColor, .white, settings.theme.secondaryColor], startPoint: .leading, endPoint: .trailing))
                            .shadow(color: settings.theme.primaryColor.opacity(0.9), radius: 40)
                            .shadow(color: settings.theme.primaryColor.opacity(0.4), radius: 15)
                            .opacity(frame.nameOpacity)
                            .scaleEffect(frame.nameScale)
                    }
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
