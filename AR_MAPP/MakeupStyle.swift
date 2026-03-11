//
//  MakeupStyle.swift
//  AR_MAPP
//
//  Created by Michael  Sostre on 3/11/26.
//

import Foundation
import simd

/// Represents a complete makeup look
struct MakeupStyle: Codable, Identifiable {
    let id: UUID
    let name: String
    let lipstick: LipstickStyle?
    let blush: BlushStyle?
    let eyeshadow: EyeshadowStyle?
    let foundation: FoundationStyle?
    
    init(id: UUID = UUID(), name: String, lipstick: LipstickStyle? = nil, blush: BlushStyle? = nil, eyeshadow: EyeshadowStyle? = nil, foundation: FoundationStyle? = nil) {
        self.id = id
        self.name = name
        self.lipstick = lipstick
        self.blush = blush
        self.eyeshadow = eyeshadow
        self.foundation = foundation
    }
}

// MARK: - Lipstick

struct LipstickStyle: Codable {
    let color: RGBAColor
    let finish: LipstickFinish
    let opacity: Float // 0.0 to 1.0
    
    enum LipstickFinish: String, Codable {
        case matte
        case glossy
        case satin
    }
}

// MARK: - Blush

struct BlushStyle: Codable {
    let color: RGBAColor
    let intensity: Float // 0.0 to 1.0
    let placement: BlushPlacement
    
    enum BlushPlacement: String, Codable {
        case apples // On the apple of cheeks
        case contour // Along cheekbones
        case draping // Elongated upward
    }
}

// MARK: - Eyeshadow

struct EyeshadowStyle: Codable {
    let baseColor: RGBAColor
    let lidColor: RGBAColor?
    let creaseColor: RGBAColor?
    let intensity: Float
}

// MARK: - Foundation

struct FoundationStyle: Codable {
    let color: RGBAColor
    let coverage: Coverage
    let finish: FoundationFinish
    
    enum Coverage: String, Codable {
        case light
        case medium
        case full
    }
    
    enum FoundationFinish: String, Codable {
        case matte
        case dewy
        case natural
    }
}

// MARK: - Color Helper

struct RGBAColor: Codable {
    var red: Float
    var green: Float
    var blue: Float
    var alpha: Float
    
    init(red: Float, green: Float, blue: Float, alpha: Float = 1.0) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }
    
    // Convert to SIMD for Metal shaders
    var simd: simd_float4 {
        return simd_float4(red, green, blue, alpha)
    }
    
    // Predefined colors for MVP
    static let naturalPink = RGBAColor(red: 0.95, green: 0.70, blue: 0.70, alpha: 0.7)
    static let redLipstick = RGBAColor(red: 0.85, green: 0.15, blue: 0.15, alpha: 0.8)
    static let nudeLipstick = RGBAColor(red: 0.88, green: 0.65, blue: 0.58, alpha: 0.75)
    static let berryLipstick = RGBAColor(red: 0.65, green: 0.25, blue: 0.35, alpha: 0.8)
    static let peachBlush = RGBAColor(red: 0.95, green: 0.65, blue: 0.55, alpha: 0.4)
    static let roseBlush = RGBAColor(red: 0.90, green: 0.50, blue: 0.55, alpha: 0.45)
}

// MARK: - Preset Styles

extension MakeupStyle {
    
    /// Default MVP makeup looks
    static let presets: [MakeupStyle] = [
        // Natural Look
        MakeupStyle(
            name: "Natural",
            lipstick: LipstickStyle(color: .nudeLipstick, finish: .satin, opacity: 0.6),
            blush: BlushStyle(color: .peachBlush, intensity: 0.3, placement: .apples),
            eyeshadow: nil,
            foundation: nil
        ),
        
        // Bold Red
        MakeupStyle(
            name: "Bold Red",
            lipstick: LipstickStyle(color: .redLipstick, finish: .matte, opacity: 0.9),
            blush: BlushStyle(color: .roseBlush, intensity: 0.4, placement: .contour),
            eyeshadow: nil,
            foundation: nil
        ),
        
        // Soft Berry
        MakeupStyle(
            name: "Soft Berry",
            lipstick: LipstickStyle(color: .berryLipstick, finish: .glossy, opacity: 0.75),
            blush: BlushStyle(color: .roseBlush, intensity: 0.35, placement: .apples),
            eyeshadow: nil,
            foundation: nil
        ),
        
        // No Makeup
        MakeupStyle(
            name: "No Makeup",
            lipstick: nil,
            blush: nil,
            eyeshadow: nil,
            foundation: nil
        )
    ]
}

// MARK: - Recommendation Engine (Simple MVP Version)

struct MakeupRecommendation {
    let style: MakeupStyle
    let confidence: Float // 0.0 to 1.0
    let reason: String
}

class SimpleMakeupRecommender {
    
    /// Simple rule-based recommendations for MVP
    /// Your backend engineer will build a more sophisticated version
    static func recommend(for skinTone: FaceAnalyzer.SkinTone) -> [MakeupRecommendation] {
        var recommendations: [MakeupRecommendation] = []
        
        switch skinTone {
        case .veryLight, .light:
            recommendations = [
                MakeupRecommendation(
                    style: MakeupStyle.presets[0], // Natural
                    confidence: 0.9,
                    reason: "Soft nude tones complement lighter skin"
                ),
                MakeupRecommendation(
                    style: MakeupStyle.presets[2], // Soft Berry
                    confidence: 0.85,
                    reason: "Berry tones add warmth"
                )
            ]
            
        case .medium, .tan:
            recommendations = [
                MakeupRecommendation(
                    style: MakeupStyle.presets[1], // Bold Red
                    confidence: 0.95,
                    reason: "Classic red lips look stunning on medium skin tones"
                ),
                MakeupRecommendation(
                    style: MakeupStyle.presets[2], // Soft Berry
                    confidence: 0.88,
                    reason: "Rich berry shades complement your warmth"
                )
            ]
            
        case .dark, .veryDark:
            recommendations = [
                MakeupRecommendation(
                    style: MakeupStyle.presets[1], // Bold Red
                    confidence: 0.92,
                    reason: "Deep reds create beautiful contrast"
                ),
                MakeupRecommendation(
                    style: MakeupStyle.presets[2], // Soft Berry
                    confidence: 0.90,
                    reason: "Berry tones enhance your natural beauty"
                )
            ]
        }
        
        return recommendations
    }
}
