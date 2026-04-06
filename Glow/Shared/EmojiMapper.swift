import SwiftUI

enum EmojiCategory: String, CaseIterable {
    case yellowFace, heart, skull, animal, flag, star, fire, gem, moon, cloud
    case food, tree, pumpkin, clover, music, rainbow, lightning, snowflake
    case alien, globe, handGesture, sport, vehicle, flower, wave, defaultShape
}
struct EmojiColorPalette {
    let primary, secondary, accent, glow: Color
    init(_ p: Color,_ s: Color,_ a: Color,_ g: Color){primary=p;secondary=s;accent=a;glow=g}
}
struct AnimationHints {
    let rotationSpeed,turbulence,riseVelocity,waveAmplitude,pulseRate:Double
    let particleDensity:Int
    static let `default`=AnimationHints(0.6,0.1,0,0,0,600)
    init(_ r:Double,_ t:Double,_ rv:Double,_ wa:Double,_ pr:Double,_ pd:Int){
        rotationSpeed=r;turbulence=t;riseVelocity=rv;waveAmplitude=wa;pulseRate=pr;particleDensity=pd
    }
}
struct EmojiMapping {
    let emoji:String; let category:EmojiCategory
    let shape:GlowShape; let palette:EmojiColorPalette
    let animationHints:AnimationHints
    let faceVariant: ShapeLibrary.FaceVariant
}

enum EmojiMapper {
    static func map(_ emoji: String) -> EmojiMapping {
        let cat = classifyFull(emoji)
        return EmojiMapping(emoji:emoji, category:cat, shape:shapeFor(cat),
                            palette:paletteFor(emoji,cat), animationHints:hintsFor(cat),
                            faceVariant: faceVariantFor(emoji))
    }
    private static func shapeFor(_ cat: EmojiCategory) -> GlowShape {
        switch cat {
        case .yellowFace: return .face
        case .heart:      return .heart
        case .skull:      return .skull
        case .animal:     return .animalBlob
        case .flag:       return .wavingPlane
        case .star:       return .star
        case .fire:       return .fire
        case .gem:        return .diamond
        case .moon:       return .crescent
        case .cloud:      return .cloud
        case .food:       return .disc
        case .tree:       return .cone
        case .pumpkin:    return .ribbedSphere
        case .clover:     return .clover
        case .music:      return .musicNote
        case .rainbow:    return .arc
        case .lightning:  return .bolt
        case .snowflake:  return .snowflake
        case .alien:      return .face  // alien face
        case .globe:      return .globe
        case .flower:     return .flower
        case .wave:       return .wave
        default:          return .sphere
        }
    }
    private static func paletteFor(_ emoji:String,_ cat:EmojiCategory)->EmojiColorPalette{
        switch emoji {
        case "💜": return EmojiColorPalette(.purple,Color(red:0.5,green:0,blue:0.6),Color(red:0.8,green:0.5,blue:1),.purple.opacity(0.7))
        case "💚": return EmojiColorPalette(Color(red:0,green:0.8,blue:0.2),Color(red:0,green:0.5,blue:0.1),Color(red:0.5,green:1,blue:0.5),.green.opacity(0.6))
        case "💛": return EmojiColorPalette(Color(red:1,green:0.9,blue:0),Color(red:0.9,green:0.7,blue:0),.white,.yellow.opacity(0.6))
        case "🖤": return EmojiColorPalette(Color(red:0.15,green:0.15,blue:0.15),Color(red:0.3,green:0.3,blue:0.35),Color(red:0.5,green:0.5,blue:0.6),.gray.opacity(0.3))
        case "🤍": return EmojiColorPalette(.white,Color(red:0.9,green:0.9,blue:0.95),.white,.white.opacity(0.5))
        case "🧡": return EmojiColorPalette(Color(red:1,green:0.55,blue:0),Color(red:0.9,green:0.4,blue:0),Color(red:1,green:0.8,blue:0.4),.orange.opacity(0.7))
        default:   return catPalette(cat)
        }
    }
    private static func catPalette(_ cat:EmojiCategory)->EmojiColorPalette{
        switch cat {
        case .yellowFace: return EmojiColorPalette(Color(red:1,green:0.83,blue:0),Color(red:1,green:0.65,blue:0),.white,Color(red:1,green:0.9,blue:0.3).opacity(0.6))
        case .heart:      return EmojiColorPalette(Color(red:0.95,green:0.2,blue:0.3),Color(red:0.8,green:0.1,blue:0.2),Color(red:1,green:0.6,blue:0.7),Color(red:1,green:0.3,blue:0.4).opacity(0.7))
        case .skull:      return EmojiColorPalette(Color(red:0.92,green:0.9,blue:0.88),Color(red:0.7,green:0.68,blue:0.65),.white,Color(red:0.8,green:0.8,blue:0.9).opacity(0.4))
        case .fire:       return EmojiColorPalette(Color(red:1,green:0.4,blue:0),Color(red:1,green:0.8,blue:0),Color(red:1,green:1,blue:0.6),Color(red:1,green:0.5,blue:0).opacity(0.8))
        case .star:       return EmojiColorPalette(Color(red:1,green:0.9,blue:0.2),Color(red:1,green:0.7,blue:0),.white,Color(red:1,green:1,blue:0.4).opacity(0.7))
        case .gem:        return EmojiColorPalette(Color(red:0.4,green:0.8,blue:1),Color(red:0.2,green:0.5,blue:0.9),.white,Color(red:0.5,green:0.8,blue:1).opacity(0.8))
        case .moon:       return EmojiColorPalette(Color(red:0.98,green:0.92,blue:0.6),Color(red:0.85,green:0.78,blue:0.4),.white,Color(red:1,green:0.95,blue:0.6).opacity(0.5))
        case .snowflake:  return EmojiColorPalette(Color(red:0.7,green:0.9,blue:1),Color(red:0.4,green:0.7,blue:0.95),.white,Color(red:0.8,green:0.95,blue:1).opacity(0.6))
        case .tree:       return EmojiColorPalette(Color(red:0.1,green:0.6,blue:0.15),Color(red:0.15,green:0.4,blue:0.1),Color(red:0.6,green:0.9,blue:0.3),Color(red:0.2,green:0.8,blue:0.2).opacity(0.5))
        case .rainbow:    return EmojiColorPalette(Color(red:0.9,green:0.2,blue:0.2),Color(red:0.2,green:0.4,blue:0.9),Color(red:0.1,green:0.8,blue:0.2),.white.opacity(0.4))
        case .lightning:  return EmojiColorPalette(Color(red:1,green:0.95,blue:0.3),Color(red:1,green:0.7,blue:0),.white,Color(red:1,green:1,blue:0.5).opacity(0.9))
        case .globe,.wave:return EmojiColorPalette(Color(red:0.1,green:0.4,blue:0.8),Color(red:0.1,green:0.6,blue:0.4),.white,Color(red:0.2,green:0.6,blue:1).opacity(0.5))
        case .flower:     return EmojiColorPalette(Color(red:1,green:0.5,blue:0.7),Color(red:0.9,green:0.3,blue:0.5),Color(red:1,green:0.8,blue:0.9),Color(red:1,green:0.5,blue:0.7).opacity(0.6))
        default:          return EmojiColorPalette(Color(red:0.5,green:0.4,blue:0.9),Color(red:0.3,green:0.6,blue:0.95),.white,Color(red:0.5,green:0.5,blue:1).opacity(0.6))
        }
    }
    private static func faceVariantFor(_ emoji: String) -> ShapeLibrary.FaceVariant {
        guard let v = emoji.unicodeScalars.first?.value else { return .neutral }
        switch v {
        case 0x1F602, 0x1F923: return .laughingCry  // 😂🤣
        case 0x1F60D, 0x1F970: return .heartEyes    // 😍🥰
        case 0x1F62D, 0x1F622: return .crying       // 😭😢
        case 0x1F618, 0x1F617, 0x1F619: return .winkKiss  // 😘😗😙
        case 0x1F60E, 0x1F913: return .sunglasses   // 😎🤓
        case 0x1F608, 0x1F47F: return .devilHorns   // 😈👿
        case 0x1F97A, 0x1F499: return .pleading     // 🥺
        case 0x1F929, 0x1F60F: return .starEyes     // 🤩😏
        case 0x1F620, 0x1F621, 0x1F624, 0x1F92C: return .angry  // 😠😡😤🤬
        case 0x1F922, 0x1F92E: return .sick         // 🤢🤮
        default: return .neutral
        }
    }

    private static func hintsFor(_ cat:EmojiCategory)->AnimationHints{
        switch cat {
        case .fire:      return AnimationHints(0.2,0.8,0.3,0,0,700)
        case .heart:     return AnimationHints(0.5,0.05,0,0,1.2,800)
        case .flag:      return AnimationHints(0.1,0,0,0.3,0,500)
        case .wave:      return AnimationHints(0.2,0.2,0,0.5,0,600)
        case .star:      return AnimationHints(1.0,0.1,0,0,0.8,500)
        case .lightning: return AnimationHints(1.5,0.3,0,0,2.0,400)
        case .snowflake: return AnimationHints(0.3,0.05,-0.05,0,0,400)
        case .cloud:     return AnimationHints(0.15,0.15,0,0.1,0,600)
        default:         return .default
        }
    }
    // Handles full emoji sequences including ZWJ, skin tones, gender modifiers
    private static func classifyFull(_ emoji: String) -> EmojiCategory {
        // Strip skin tone modifiers (U+1F3FB-1F3FF) and variation selectors (U+FE0F)
        let scalars = emoji.unicodeScalars.filter { v in
            !(v.value >= 0x1F3FB && v.value <= 0x1F3FF) && v.value != 0xFE0F
        }
        // ZWJ sequences: check each component
        for scalar in scalars {
            let cat = classify(String(scalar))
            if cat != .defaultShape { return cat }
        }
        return classify(emoji)
    }

    private static func classify(_ emoji: String) -> EmojiCategory {
        guard let v = emoji.unicodeScalars.first?.value else { return .defaultShape }
        if yellowFaces.contains(v)                     { return .yellowFace }
        if v==0x2764||v==0x1F9E1||(v>=0x1F495&&v<=0x1F49C)||v==0x1F5A4||v==0x1F90D||v==0x1F90E { return .heart }
        if v==0x1F480||v==0x2620                       { return .skull }
        if (v>=0x1F1E0&&v<=0x1F1FF)||v==0x1F3F4        { return .flag }
        if (v>=0x1F400&&v<=0x1F43E)||(v>=0x1F980&&v<=0x1F9AE) { return .animal }
        if v==0x2B50||v==0x1F31F||v==0x2728||v==0x1F4AB { return .star }
        if v==0x1F525                                  { return .fire }
        if v==0x1F48E                                  { return .gem }
        if v==0x1F319||v==0x1F31B||v==0x1F31C         { return .moon }
        if v==0x2601||v==0x26C5                        { return .cloud }
        if v==0x1F308                                  { return .rainbow }
        if v==0x26A1||v==0x1F329                       { return .lightning }
        if v==0x2744||v==0x1F328                       { return .snowflake }
        if v==0x1F47D||v==0x1F47E                      { return .alien }
        if v==0x1F30D||v==0x1F30E||v==0x1F30F         { return .globe }
        if (v>=0x1F345&&v<=0x1F37F)||(v>=0x1F950&&v<=0x1F9C0) { return .food }
        if v==0x1F384||v==0x1F332||v==0x1F334||v==0x1F335 { return .tree }
        if v==0x1F383                                  { return .pumpkin }
        if v==0x1F340                                  { return .clover }
        if v==0x1F3B5||v==0x1F3B6||v==0x1F3B8||v==0x1F3B9 { return .music }
        if v==0x1F338||v==0x1F33A||v==0x1F33B||v==0x1F33C { return .flower }
        if v==0x1F30A                                  { return .wave }
        // Gestures & people
        if v==0x1F64F||v==0x1F937||v==0x1F926||(v>=0x1F44F&&v<=0x1F453)||v==0x1F4AA||v==0x1F64C||v==0x1F485 { return .handGesture }
        if v==0x1F440                          { return .yellowFace } // eyes
        // New face emojis (2021+)
        if (v>=0x1FAE0&&v<=0x1FAE8)||(v>=0x1FAF0&&v<=0x1FAF8) { return .yellowFace }
        // Celebration
        if v==0x1F389||v==0x1F382||v==0x1F38A||v==0x1F388 { return .star }
        // Symbols
        if v==0x2705||v==0x1F4AF||v==0x274C   { return .star }
        // Brain/organs
        if v==0x1F9E0||v==0x1FAC0||v==0x1FAC1 { return .defaultShape }
        // Money
        if v==0x1F4B0||v==0x1F4B8||v==0x1F4B5||v==0x1F4B6||v==0x1F4B7 { return .food }
        // Buildings
        if (v>=0x1F3E0&&v<=0x1F3F0)           { return .tree }
        // Vehicles
        if (v>=0x1F680&&v<=0x1F6A3)||(v>=0x1F695&&v<=0x1F6A2)||v==0x2708 { return .vehicle }
        // Gaming
        if v==0x1F3AE||v==0x1F3AF||v==0x1F3B0||v==0x1F3B2||v==0x1F3B3 { return .food }
        // Sports
        if v==0x26BD||v==0x1F3C0||v==0x1F3BE||v==0x1F3B1 { return .defaultShape }
        return .defaultShape
    }
    private static let yellowFaces: Set<UInt32> = {
        var s: Set<UInt32> = []
        (0x1F600...0x1F637).forEach { s.insert(UInt32($0)) }
        (0x1F970...0x1F97B).forEach { s.insert(UInt32($0)) }
        (0x1F920...0x1F92F).forEach { s.insert(UInt32($0)) }
        (0x1F911...0x1F91F).forEach { s.insert(UInt32($0)) }
        return s
    }()
}
