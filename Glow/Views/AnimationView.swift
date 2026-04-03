import SwiftUI

struct AnimationView: View {
    @EnvironmentObject var settings: GlowSettings
    @Binding var showSettings: Bool
    
    private let engine = BlobEngine()
    @State private var startTime: Date?
    @State private var touchPoint: CGPoint?
    @State private var shimmerPhase: CGFloat = 0
    @State private var initialized = false
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Background
                settings.theme.gradient
                    .ignoresSafeArea()
                
                // Animation canvas — pure function of time
                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                    let elapsed = startTime.map { timeline.date.timeIntervalSince($0) } ?? 0
                    let frame = engine.computeFrame(
                        at: elapsed,
                        shape: settings.shape,
                        speed: settings.speed.multiplier,
                        touchPoint: touchPoint
                    )
                    
                    ZStack {
                        // Metaball canvas
                        Canvas { context, size in
                            for blob in frame.blobs {
                                let r = blob.radius * 1.5
                                let rect = CGRect(
                                    x: blob.position.x - r,
                                    y: blob.position.y - r,
                                    width: r * 2,
                                    height: r * 2
                                )
                                let gradient = Gradient(stops: [
                                    .init(color: blob.color.opacity(0.9), location: 0),
                                    .init(color: blob.color.opacity(0.6), location: 0.4),
                                    .init(color: blob.color.opacity(0.1), location: 0.8),
                                    .init(color: blob.color.opacity(0), location: 1.0),
                                ])
                                context.fill(
                                    Circle().path(in: rect),
                                    with: .radialGradient(gradient, center: blob.position, startRadius: 0, endRadius: r)
                                )
                                
                                // Glass highlight
                                let hlRect = CGRect(
                                    x: blob.position.x - blob.radius * 0.4,
                                    y: blob.position.y - blob.radius * 0.6,
                                    width: blob.radius * 0.8,
                                    height: blob.radius * 0.4
                                )
                                context.fill(
                                    Ellipse().path(in: hlRect),
                                    with: .color(.white.opacity(0.12))
                                )
                            }
                        }
                        .blur(radius: 18)
                        .contrast(2.2)
                        .brightness(0.02)
                        .drawingGroup()
                        
                        // Name reveal
                        if frame.showName {
                            ZStack {
                                Text(settings.name)
                                    .font(.system(size: 48, weight: .bold, design: .rounded))
                                    .foregroundColor(settings.theme.primaryColor)
                                    .blur(radius: 20)
                                    .opacity(frame.nameOpacity * 0.7)
                                
                                Text(settings.name)
                                    .font(.system(size: 48, weight: .bold, design: .rounded))
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [settings.theme.primaryColor, .white, settings.theme.primaryColor],
                                            startPoint: UnitPoint(x: shimmerPhase - 0.3, y: 0),
                                            endPoint: UnitPoint(x: shimmerPhase + 0.3, y: 1)
                                        )
                                    )
                                    .shadow(color: settings.theme.primaryColor.opacity(0.5), radius: 10)
                                    .opacity(frame.nameOpacity)
                                    .scaleEffect(frame.nameScale)
                            }
                        }
                    }
                }
                
                // UI overlay
                VStack {
                    HStack {
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 20))
                                .foregroundColor(.white.opacity(0.6))
                                .frame(width: 44, height: 44)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    
                    Spacer()
                    
                    Text("Tap anywhere · Double-tap for name")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.3))
                        .padding(.bottom, 30)
                }
            }
            .onAppear {
                if !initialized {
                    engine.setup(size: geo.size, colors: settings.theme.blobColors, count: settings.blobCount)
                    startTime = Date()
                    initialized = true
                    withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
                        shimmerPhase = 1.5
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(count: 2) {
                // Double tap — force name reveal by jumping startTime
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
            }
            .onTapGesture {
                let generator = UIImpactFeedbackGenerator(style: .light)
                generator.impactOccurred()
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        touchPoint = value.location
                    }
                    .onEnded { _ in
                        touchPoint = nil
                    }
            )
        }
        .ignoresSafeArea()
    }
}
