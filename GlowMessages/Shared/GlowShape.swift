import Foundation

enum GlowShape: String, CaseIterable, Identifiable {
    case heart, sphere, face, star, diamond, infinity
    case skull, animalBlob, wavingPlane, fire, crescent, cloud
    case disc, cone, ribbedSphere, clover, musicNote, arc
    case bolt, snowflake, elongatedSphere, globe, flower, wave
    var id: String { rawValue }
    var displayName: String { rawValue.capitalized }
}
