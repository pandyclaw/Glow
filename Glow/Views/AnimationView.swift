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
                    AnimationCanvas(
                        engine: engine,
                        startTime: startTime,
                        settings: settings,
                        touchPoint: touchPoint,
                        isSetup: isSetup
                    )
                }
                
                // UI overlay
                VStack {
                    HStack {
                        Button { showSettings = true } label: {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 20))
                                .foregroundColor(.white.opacity(0.6))
                                .frame(width: 44, height: 44)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        Spacer()
                        
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color.white.opacity(0.4))
                                .frame(width: 5, height: 5)
                            Text("Tap to interact")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(.white.opacity(0.4))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.ultraThinMaterial, in: Capsule())
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    
                    Spacer()
                }
            }
            .onAppear {
                if !isSetup {
                    engine.setup(size: geo.size, colors: settings.theme.blobColors, count: settings.blobCount)
                    startTime = Date()
                    isSetup = true
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { touchPoint = $0.location }
                    .onEnded { _ in touchPoint = nil }
            )
        }
        .ignoresSafeArea()
    }
}

// Separate view that reads the timeline date and computes the frame
struct AnimationCanvas: View {
    let engine: BlobEngine
    let startTime: Date?
    let settings: GlowSettings
    let touchPoint: CGPoint?
    let isSetup: Bool
    
    var body: some View {
        let elapsed = startTime.map { Date().timeIntervalSince($0) } ?? 0
        let frame = isSetup
            ? engine.computeFrame(at: elapsed, shape: settings.shape, speed: settings.speed.multiplier, touchPoint: touchPoint, manualRevealElapsed: nil)
            : FrameData(blobs: [], phase: .freeFloat, showName: false, nameOpacity: 0, nameScale: 0.5)
        
        ZStack {
            // METABALL RENDERING: Multi-layer with high blur for organic merge
            
            // Layer 1: Outer glow (soft, diffuse)
            ForEach(0..<frame.blobs.count, id: \.self) { i in
                let blob = frame.blobs[i]
                Circle()
                    .fill(blob.color.opacity(0.25))
                    .frame(width: blob.radius * 4, height: blob.radius * 4)
                    .blur(radius: 35)
                    .position(blob.position)
            }
            
            // Layer 2: Main blob (radial gradient)
            ForEach(0..<frame.blobs.count, id: \.self) { i in
                let blob = frame.blobs[i]
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [blob.color.opacity(0.95), blob.color.opacity(0.5), blob.color.opacity(0)],
                            center: .center,
                            startRadius: 0,
                            endRadius: blob.radius * 1.5
                        )
                    )
                    .frame(width: blob.radius * 3, height: blob.radius * 3)
                    .blur(radius: 25)
                    .position(blob.position)
            }
            
            // Layer 3: Core (solid center)
            ForEach(0..<frame.blobs.count, id: \.self) { i in
                let blob = frame.blobs[i]
                Circle()
                    .fill(blob.color.opacity(0.8))
                    .frame(width: blob.radius * 1.8, height: blob.radius * 1.8)
                    .blur(radius: 8)
                    .position(blob.position)
            }
            
            // Glass highlight (subtle shine)
            ForEach(0..<frame.blobs.count, id: \.self) { i in
                let blob = frame.blobs[i]
                Ellipse()
                    .fill(.white.opacity(0.12))
                    .frame(width: blob.radius * 0.9, height: blob.radius * 0.5)
                    .position(x: blob.position.x - blob.radius * 0.2, y: blob.position.y - blob.radius * 0.2)
                    .blur(radius: 3)
            }
            
            // Name reveal with shimmer
            if frame.showName {
                Text(settings.name)
                    .font(.system(size: 54, weight: .bold, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [settings.theme.primaryColor, .white, settings.theme.secondaryColor],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .shadow(color: settings.theme.primaryColor.opacity(0.9), radius: 40)
                    .shadow(color: settings.theme.primaryColor.opacity(0.4), radius: 15)
                    .opacity(frame.nameOpacity)
                    .scaleEffect(frame.nameScale)
            }
        }
        .brightness(0.05)  // Slight overall brightening for luxury feel
    }
}
