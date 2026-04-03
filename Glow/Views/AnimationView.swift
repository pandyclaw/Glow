import SwiftUI

struct HeartPath: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cx = rect.midX
        let cy = rect.midY
        let scale = min(rect.width, rect.height) * 0.45
        let steps = 100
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
                        : FrameData(blobs: [], phase: .freeFloat, showName: false, nameOpacity: 0, nameScale: 0.5, pulseRings: [], pulseCenter: .zero, shapeOpacity: 0, nameBlur: 20)
                    
                    ZStack {
                        // Glowing shape outline (fades in during convergence, stays during hold)
                        if frame.shapeOpacity > 0 {
                            shapeView(for: settings.shape, in: geo.size)
                                .fill(
                                    RadialGradient(
                                        colors: [
                                            settings.theme.primaryColor.opacity(0.25 * frame.shapeOpacity),
                                            settings.theme.secondaryColor.opacity(0.1 * frame.shapeOpacity),
                                            .clear
                                        ],
                                        center: .center,
                                        startRadius: 0,
                                        endRadius: min(geo.size.width, geo.size.height) * 0.3
                                    )
                                )
                                .blur(radius: 15)
                            
                            shapeView(for: settings.shape, in: geo.size)
                                .stroke(
                                    LinearGradient(
                                        colors: [
                                            settings.theme.primaryColor.opacity(0.6 * frame.shapeOpacity),
                                            settings.theme.secondaryColor.opacity(0.4 * frame.shapeOpacity)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    lineWidth: 1.5
                                )
                                .blur(radius: 4)
                        }
                        
                        // Pulse rings
                        ForEach(0..<frame.pulseRings.count, id: \.self) { i in
                            let ring = frame.pulseRings[i]
                            Circle()
                                .stroke(ring.color.opacity(ring.opacity), lineWidth: 2)
                                .frame(width: ring.radius * 2, height: ring.radius * 2)
                                .position(frame.pulseCenter)
                                .blur(radius: 5)
                        }
                        
                        // Blob canvas
                        Canvas { ctx, size in
                            for b in frame.blobs {
                                // Outer glow
                                let r1 = b.radius * 2.0
                                let rect1 = CGRect(x: b.position.x-r1, y: b.position.y-r1, width: r1*2, height: r1*2)
                                ctx.fill(Circle().path(in: rect1), with: .radialGradient(
                                    Gradient(stops: [
                                        .init(color: b.color.opacity(0.4), location: 0),
                                        .init(color: b.color.opacity(0.1), location: 0.5),
                                        .init(color: b.color.opacity(0), location: 1),
                                    ]),
                                    center: b.position, startRadius: 0, endRadius: r1))
                                
                                // Main body
                                let r2 = b.radius * 1.2
                                let rect2 = CGRect(x: b.position.x-r2, y: b.position.y-r2, width: r2*2, height: r2*2)
                                ctx.fill(Circle().path(in: rect2), with: .radialGradient(
                                    Gradient(stops: [
                                        .init(color: b.color.opacity(0.9), location: 0),
                                        .init(color: b.color.opacity(0.5), location: 0.5),
                                        .init(color: b.color.opacity(0), location: 1),
                                    ]),
                                    center: b.position, startRadius: 0, endRadius: r2))
                            }
                        }
                        .blur(radius: 18)
                        .contrast(1.6)
                        .brightness(0.05)
                        .drawingGroup()
                        .allowsHitTesting(false)
                        
                        // Name — emerges from center with blur clearing
                        if frame.nameOpacity > 0.01 {
                            Text(settings.name)
                                .font(.system(size: 52, weight: .bold, design: .rounded))
                                .tracking(1.5)
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [settings.theme.primaryColor, .white, settings.theme.secondaryColor],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .shadow(color: settings.theme.primaryColor.opacity(0.8 * frame.nameOpacity), radius: 30)
                                .shadow(color: settings.theme.primaryColor.opacity(0.3 * frame.nameOpacity), radius: 10)
                                .opacity(frame.nameOpacity)
                                .scaleEffect(frame.nameScale)
                                .blur(radius: frame.nameBlur)
                        }
                    }
                }
                
                // Settings button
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
    
    
    func shapeView(for shape: ShapeType, in size: CGSize) -> some Shape {
        HeartPath()
            
    }
}
