import SwiftUI

struct AnimationView: View {
    @EnvironmentObject var settings: GlowSettings
    @Binding var showSettings: Bool
    
    @State private var engine = BlobEngine()
    @State private var startTime: Date? = nil
    @State private var touchPoint: CGPoint? = nil
    @State private var isSetup = false
    @State private var geoSize: CGSize = .zero
    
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
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    
                    Spacer()
                    
                    Text("Tap · Drag to attract · Double-tap for name")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.3))
                        .padding(.bottom, 30)
                }
            }
            .onAppear {
                if !isSetup {
                    geoSize = geo.size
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
        let frame = isSetup ? engine.computeFrame(at: elapsed, shape: settings.shape, speed: settings.speed.multiplier, touchPoint: touchPoint, manualRevealElapsed: nil) : FrameData(blobs: [], phase: .freeFloat, showName: false, nameOpacity: 0, nameScale: 0.5)
        
        ZStack {
            // Glowing blob circles
            ForEach(0..<frame.blobs.count, id: \.self) { i in
                let blob = frame.blobs[i]
                
                // Outer glow
                Circle()
                    .fill(blob.color.opacity(0.4))
                    .frame(width: blob.radius * 3, height: blob.radius * 3)
                    .blur(radius: 25)
                    .position(blob.position)
                
                // Inner solid blob
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [blob.color, blob.color.opacity(0.6)],
                            center: .center,
                            startRadius: 0,
                            endRadius: blob.radius
                        )
                    )
                    .frame(width: blob.radius * 2, height: blob.radius * 2)
                    .blur(radius: 12)
                    .position(blob.position)
                
                // Glass highlight
                Ellipse()
                    .fill(.white.opacity(0.15))
                    .frame(width: blob.radius * 0.8, height: blob.radius * 0.4)
                    .position(x: blob.position.x, y: blob.position.y - blob.radius * 0.3)
                    .blur(radius: 4)
            }
            
            // Name reveal
            if frame.showName {
                Text(settings.name)
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [settings.theme.primaryColor, .white, settings.theme.secondaryColor],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .shadow(color: settings.theme.primaryColor, radius: 30)
                    .shadow(color: settings.theme.primaryColor.opacity(0.5), radius: 10)
                    .opacity(frame.nameOpacity)
                    .scaleEffect(frame.nameScale)
            }
            
            // Phase indicator
            VStack {
                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Circle()
                            .fill(phaseColor(frame.phase))
                            .frame(width: 6, height: 6)
                        Text(phaseName(frame.phase, settings: settings))
                            .font(.system(size: 12, design: .rounded))
                            .foregroundColor(.white.opacity(0.4))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.ultraThinMaterial, in: Capsule())
                }
                .padding(.trailing, 20)
                .padding(.top, 60)
                Spacer()
            }
        }
    }
    
    func phaseName(_ phase: AnimationPhase, settings: GlowSettings) -> String {
        switch phase {
        case .freeFloat: return "Flowing"
        case .converging: return "Forming"
        case .holdingShape: return settings.shape.displayName
        case .nameReveal: return settings.name
        case .scattering: return "Drifting"
        }
    }
    
    func phaseColor(_ phase: AnimationPhase) -> Color {
        switch phase {
        case .freeFloat: return .cyan
        case .converging: return .orange
        case .holdingShape: return .green
        case .nameReveal: return .pink
        case .scattering: return .purple
        }
    }
}
