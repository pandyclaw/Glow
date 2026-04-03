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
                    let frame = isSetup ? engine.computeFrame(at: elapsed, shape: settings.shape, speed: settings.speed.multiplier, touchPoint: touchPoint) : FrameData(blobs: [], phase: .freeFloat, showName: false, nameOpacity: 0, nameScale: 0.5, pulseRings: [], pulseCenter: .zero)
                    
                    ZStack {
                        // Ocean wave pulse rings (concentric circles from center)
                        ForEach(0..<frame.pulseRings.count, id: \.self) { i in
                            let ring = frame.pulseRings[i]
                            Circle()
                                .stroke(ring.color.opacity(ring.opacity), lineWidth: 2.5)
                                .frame(width: ring.radius * 2, height: ring.radius * 2)
                                .position(frame.pulseCenter)
                                .blur(radius: 6)
                            
                            Circle()
                                .fill(ring.color.opacity(ring.opacity * 0.15))
                                .frame(width: ring.radius * 2, height: ring.radius * 2)
                                .position(frame.pulseCenter)
                                .blur(radius: 15)
                        }
                        
                        // Metaball rendering via Canvas
                        Canvas { ctx, size in
                            // Outer glow
                            for b in frame.blobs {
                                let r = b.radius * 2.0
                                let rect = CGRect(x: b.position.x-r, y: b.position.y-r, width: r*2, height: r*2)
                                ctx.fill(Circle().path(in: rect), with: .radialGradient(
                                    Gradient(stops: [
                                        .init(color: b.color.opacity(0.35), location: 0),
                                        .init(color: b.color.opacity(0.1), location: 0.6),
                                        .init(color: b.color.opacity(0), location: 1),
                                    ]),
                                    center: b.position, startRadius: 0, endRadius: r))
                            }
                            // Main body
                            for b in frame.blobs {
                                let r = b.radius * 1.3
                                let rect = CGRect(x: b.position.x-r, y: b.position.y-r, width: r*2, height: r*2)
                                ctx.fill(Circle().path(in: rect), with: .radialGradient(
                                    Gradient(stops: [
                                        .init(color: b.color.opacity(0.9), location: 0),
                                        .init(color: b.color.opacity(0.6), location: 0.5),
                                        .init(color: b.color.opacity(0), location: 1),
                                    ]),
                                    center: b.position, startRadius: 0, endRadius: r))
                            }
                            // Core
                            for b in frame.blobs {
                                let r = b.radius * 0.5
                                let rect = CGRect(x: b.position.x-r, y: b.position.y-r, width: r*2, height: r*2)
                                ctx.fill(Circle().path(in: rect), with: .color(.white.opacity(0.1)))
                            }
                        }
                        .blur(radius: 20)
                        .contrast(1.8)
                        .brightness(0.05)
                        .drawingGroup()
                        .allowsHitTesting(false)
                        
                        // Name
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
                }
                
                // iOS-native UI overlay
                VStack {
                    HStack(spacing: 12) {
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
