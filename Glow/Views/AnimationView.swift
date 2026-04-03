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
                    let f = isSetup ? engine.computeFrame(at: elapsed, shape: settings.shape, speed: settings.speed.multiplier, touchPoint: touchPoint)
                        : FrameData(blobs:[],phase:.freeFloat,showName:false,nameOpacity:0,nameScale:0,heartOpacity:0,heartScale:1,heartBlur:3,centerBlobRadius:0,centerBlobOpacity:0,pulseWaves:[],pulseCenter:.zero)
                    let hs = min(geo.size.width, geo.size.height) * 0.55
                    ZStack {
                        // Pulse waves (heart-shaped)
                        ForEach(0..<f.pulseWaves.count, id:\.self) { i in
                            let w = f.pulseWaves[i]
                            HeartShape()
                                .fill(settings.theme.primaryColor.opacity(w.opacity * 0.3))
                                .frame(width:hs,height:hs).scaleEffect(w.scale)
                                .blur(radius: 10 + CGFloat(w.scale)*3)
                                .position(f.pulseCenter)
                            HeartShape()
                                .stroke(settings.theme.primaryColor.opacity(w.opacity * 0.5), lineWidth: max(1.5, 5-CGFloat(w.scale)*0.6))
                                .frame(width:hs,height:hs).scaleEffect(w.scale)
                                .blur(radius: 6).position(f.pulseCenter)
                        }
                        // Blobs (free float + converging)
                        if f.blobs.contains(where:{$0.radius>2}) {
                            Canvas { ctx, size in
                                for b in f.blobs {
                                    guard b.radius>1 else{continue}
                                    let r1=b.radius*2.2
                                    let rect1=CGRect(x:b.position.x-r1,y:b.position.y-r1,width:r1*2,height:r1*2)
                                    ctx.fill(Circle().path(in:rect1),with:.radialGradient(
                                        Gradient(stops:[.init(color:b.color.opacity(0.4),location:0),.init(color:b.color.opacity(0.1),location:0.5),.init(color:b.color.opacity(0),location:1)]),
                                        center:b.position,startRadius:0,endRadius:r1))
                                    let r2=b.radius*1.4
                                    let rect2=CGRect(x:b.position.x-r2,y:b.position.y-r2,width:r2*2,height:r2*2)
                                    ctx.fill(Circle().path(in:rect2),with:.radialGradient(
                                        Gradient(stops:[.init(color:b.color.opacity(0.85),location:0),.init(color:b.color.opacity(0.5),location:0.6),.init(color:b.color.opacity(0),location:1)]),
                                        center:b.position,startRadius:0,endRadius:r2))
                                }
                            }.blur(radius:22).contrast(1.7).brightness(0.06).drawingGroup().allowsHitTesting(false)
                        }
                        // SOLID HEART — vivid colors, minimal blur
                        if f.heartOpacity > 0.01 {
                            // Glow aura
                            HeartShape()
                                .fill(RadialGradient(colors: settings.theme.blobColors.map{$0.opacity(f.heartOpacity*0.3)} + [.clear],
                                    center:.center,startRadius:0,endRadius:hs*0.6))
                                .frame(width:hs*1.2,height:hs*1.2).scaleEffect(f.heartScale)
                                .blur(radius:25).position(f.pulseCenter)
                            // Main filled heart with blob colors
                            HeartShape()
                                .fill(LinearGradient(
                                    colors: [
                                        settings.theme.blobColors[0].opacity(f.heartOpacity),
                                        settings.theme.blobColors[1 % settings.theme.blobColors.count].opacity(f.heartOpacity),
                                        settings.theme.blobColors[2 % settings.theme.blobColors.count].opacity(f.heartOpacity*0.9)
                                    ],
                                    startPoint:.topLeading,endPoint:.bottomTrailing))
                                .frame(width:hs,height:hs).scaleEffect(f.heartScale)
                                .blur(radius:f.heartBlur).position(f.pulseCenter)
                            // Glass shine
                            HeartShape()
                                .fill(RadialGradient(colors:[.white.opacity(f.heartOpacity*0.25),.clear],
                                    center:UnitPoint(x:0.35,y:0.3),startRadius:0,endRadius:hs*0.35))
                                .frame(width:hs,height:hs).scaleEffect(f.heartScale)
                                .position(f.pulseCenter)
                        }
                        // Center blob (heart collapses into this before becoming name)
                        if f.centerBlobRadius > 1 {
                            Circle()
                                .fill(RadialGradient(
                                    colors: settings.theme.blobColors.map{$0.opacity(f.centerBlobOpacity)} + [.clear],
                                    center:.center,startRadius:0,endRadius:f.centerBlobRadius*1.5))
                                .frame(width:f.centerBlobRadius*3,height:f.centerBlobRadius*3)
                                .blur(radius:12).position(f.pulseCenter)
                            Circle()
                                .fill(settings.theme.primaryColor.opacity(f.centerBlobOpacity*0.9))
                                .frame(width:f.centerBlobRadius*2,height:f.centerBlobRadius*2)
                                .blur(radius:6).position(f.pulseCenter)
                        }
                        // Name (emerges from center blob)
                        if f.nameOpacity > 0.01 {
                            Text(settings.name)
                                .font(.system(size:56,weight:.bold,design:.rounded)).tracking(2)
                                .foregroundStyle(LinearGradient(colors:[settings.theme.blobColors[0],.white,settings.theme.blobColors[1 % settings.theme.blobColors.count]],startPoint:.topLeading,endPoint:.bottomTrailing))
                                .shadow(color:settings.theme.primaryColor.opacity(0.9*f.nameOpacity),radius:35)
                                .shadow(color:settings.theme.primaryColor.opacity(0.4*f.nameOpacity),radius:12)
                                .opacity(f.nameOpacity).scaleEffect(f.nameScale)
                        }
                    }
                }
                VStack{HStack{Button{showSettings=true}label:{Image(systemName:"gearshape.fill").font(.system(size:18,weight:.medium)).foregroundColor(.white.opacity(0.7)).frame(width:40,height:40).background(.ultraThinMaterial,in:Circle())};Spacer()}.padding(.horizontal,20).padding(.top,12);Spacer()}
            }
            .onAppear{if !isSetup{engine.setup(size:geo.size,colors:settings.theme.blobColors,count:settings.blobCount);startTime=Date();isSetup=true}}
            .contentShape(Rectangle())
            .onTapGesture{UIImpactFeedbackGenerator(style:.soft).impactOccurred()}
            .gesture(DragGesture(minimumDistance:0).onChanged{touchPoint=$0.location}.onEnded{_ in touchPoint=nil})
        }.ignoresSafeArea()
    }
}
