import Foundation

public enum GlowShape: String, CaseIterable, Identifiable {
    case heart, sphere, star, diamond, infinity
    case skull, animalBlob, wavingPlane, fire, crescent, cloud
    case disc, cone, ribbedSphere, clover, musicNote, arc
    case bolt, snowflake, elongatedSphere, globe, flower, wave
    public var id: String { rawValue }
    public var displayName: String { rawValue.capitalized }
}
