//
//  MakeupShaderReference.metal
//  Reference implementation for makeup rendering shaders
//
//  This is a REFERENCE FILE - copy relevant parts to your actual Shaders.metal
//

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

// Import shared types (you should have these in ShaderTypes.h)
// #import "ShaderTypes.h"

// MARK: - Makeup Uniforms Structure

struct MakeupUniforms {
    float4 lipstickColor;
    float4 blushColor;
    float4 eyeshadowColor;
    float lipstickOpacity;
    float blushIntensity;
    int makeupMode; // 0 = none, 1 = lipstick only, 2 = full makeup
};

// MARK: - Vertex Output Structure

struct FaceVertexOut {
    float4 position [[position]];
    float2 texCoord;
    float3 worldPosition;
    float3 worldNormal;
};

// MARK: - Face Vertex Shader

vertex FaceVertexOut faceVertexTransform(
    uint vertexID [[vertex_id]],
    const device float3* vertices [[buffer(0)]],
    const device float2* texCoords [[buffer(1)]],
    const device float3* normals [[buffer(2)]],
    constant float4x4& projectionMatrix [[buffer(3)]],
    constant float4x4& viewMatrix [[buffer(4)]],
    constant float4x4& modelMatrix [[buffer(5)]])
{
    FaceVertexOut out;
    
    // Get vertex data
    float3 vertex = vertices[vertexID];
    float2 texCoord = texCoords[vertexID];
    float3 normal = normals[vertexID];
    
    // Transform to world space
    float4 worldPos = modelMatrix * float4(vertex, 1.0);
    out.worldPosition = worldPos.xyz;
    
    // Transform normal to world space
    float3x3 normalMatrix = float3x3(modelMatrix[0].xyz, modelMatrix[1].xyz, modelMatrix[2].xyz);
    out.worldNormal = normalize(normalMatrix * normal);
    
    // Transform to clip space
    float4 viewPos = viewMatrix * worldPos;
    out.position = projectionMatrix * viewPos;
    
    // Pass through texture coordinate
    out.texCoord = texCoord;
    
    return out;
}

// MARK: - Face Region Detection Helpers

/// Determines if texture coordinate is in lip region
bool isInLipRegion(float2 texCoord) {
    // ARKit face mesh UV coordinates for lips (approximate ranges)
    // These values may need tuning based on actual ARKit mesh
    // Upper lip: y ~0.6-0.7, Lower lip: y ~0.5-0.6
    
    float x = texCoord.x;
    float y = texCoord.y;
    
    // Lip region is roughly centered horizontally and in middle vertically
    bool inHorizontalRange = (x > 0.35 && x < 0.65);
    bool inVerticalRange = (y > 0.5 && y < 0.75);
    
    // Create smoother edges with distance-based falloff
    float centerX = 0.5;
    float distanceFromCenter = abs(x - centerX);
    float horizontalFalloff = smoothstep(0.15, 0.1, distanceFromCenter);
    
    return inHorizontalRange && inVerticalRange && (horizontalFalloff > 0.1);
}

/// Determines if texture coordinate is in cheek region (for blush)
bool isInCheekRegion(float2 texCoord) {
    float x = texCoord.x;
    float y = texCoord.y;
    
    // Cheeks are on left and right sides, middle height
    bool isLeftCheek = (x > 0.15 && x < 0.35 && y > 0.3 && y < 0.6);
    bool isRightCheek = (x > 0.65 && x < 0.85 && y > 0.3 && y < 0.6);
    
    return isLeftCheek || isRightCheek;
}

/// Calculates blush intensity with smooth falloff
float calculateBlushIntensity(float2 texCoord) {
    // Center points for left and right cheeks
    float2 leftCheekCenter = float2(0.25, 0.45);
    float2 rightCheekCenter = float2(0.75, 0.45);
    
    // Calculate distance to nearest cheek center
    float distLeft = distance(texCoord, leftCheekCenter);
    float distRight = distance(texCoord, rightCheekCenter);
    float minDist = min(distLeft, distRight);
    
    // Smooth falloff from center
    float intensity = smoothstep(0.15, 0.05, minDist);
    
    return intensity;
}

// MARK: - Face Fragment Shader (Basic)

fragment float4 faceFragmentShader(
    FaceVertexOut in [[stage_in]],
    constant MakeupUniforms& makeup [[buffer(0)]])
{
    float2 texCoord = in.texCoord;
    float4 outputColor = float4(0.0, 0.0, 0.0, 0.0); // Start transparent
    
    // Apply lipstick
    if (isInLipRegion(texCoord)) {
        float4 lipColor = makeup.lipstickColor;
        lipColor.a *= makeup.lipstickOpacity;
        
        // Edge softening
        float edgeSoftness = 1.0; // Could calculate based on distance to edge
        lipColor.a *= edgeSoftness;
        
        outputColor = lipColor;
    }
    
    // Apply blush
    if (isInCheekRegion(texCoord)) {
        float blushIntensity = calculateBlushIntensity(texCoord);
        blushIntensity *= makeup.blushIntensity;
        
        float4 blushColor = makeup.blushColor;
        blushColor.a *= blushIntensity;
        
        // Blend with existing color if we're also applying lipstick here
        outputColor = mix(outputColor, blushColor, blushColor.a);
    }
    
    return outputColor;
}

// MARK: - Advanced Fragment Shader (With Lighting)

fragment float4 faceFragmentShaderAdvanced(
    FaceVertexOut in [[stage_in]],
    constant MakeupUniforms& makeup [[buffer(0)]],
    constant float3& lightDirection [[buffer(1)]])
{
    float2 texCoord = in.texCoord;
    float3 normal = normalize(in.worldNormal);
    
    // Calculate basic lighting
    float3 lightDir = normalize(lightDirection);
    float diffuse = max(dot(normal, lightDir), 0.3); // Min ambient of 0.3
    
    float4 outputColor = float4(0.0, 0.0, 0.0, 0.0);
    
    // Apply lipstick with lighting
    if (isInLipRegion(texCoord)) {
        float4 lipColor = makeup.lipstickColor;
        
        // Modulate by lighting for more realistic look
        lipColor.rgb *= diffuse;
        lipColor.a *= makeup.lipstickOpacity;
        
        outputColor = lipColor;
    }
    
    // Apply blush
    if (isInCheekRegion(texCoord)) {
        float intensity = calculateBlushIntensity(texCoord) * makeup.blushIntensity;
        float4 blushColor = makeup.blushColor;
        
        blushColor.rgb *= diffuse;
        blushColor.a *= intensity;
        
        outputColor = mix(outputColor, blushColor, blushColor.a);
    }
    
    return outputColor;
}

// MARK: - Debugging Shader (UV Visualization)

/// Use this to visualize UV coordinates and find correct regions
fragment float4 faceDebugUVShader(FaceVertexOut in [[stage_in]]) {
    // Show UV coordinates as colors
    float r = in.texCoord.x; // Red channel = U
    float g = in.texCoord.y; // Green channel = V
    float b = 0.0;
    
    return float4(r, g, b, 1.0);
}

// MARK: - Wireframe Shader

vertex FaceVertexOut wireframeVertexShader(
    uint vertexID [[vertex_id]],
    const device float3* vertices [[buffer(0)]],
    constant float4x4& projectionMatrix [[buffer(1)]],
    constant float4x4& viewMatrix [[buffer(2)]],
    constant float4x4& modelMatrix [[buffer(3)]])
{
    FaceVertexOut out;
    
    float4 worldPos = modelMatrix * float4(vertices[vertexID], 1.0);
    float4 viewPos = viewMatrix * worldPos;
    out.position = projectionMatrix * viewPos;
    
    out.worldPosition = worldPos.xyz;
    out.texCoord = float2(0.0);
    out.worldNormal = float3(0.0, 0.0, 1.0);
    
    return out;
}

fragment float4 wireframeFragmentShader() {
    // Bright green wireframe for debugging
    return float4(0.0, 1.0, 0.0, 1.0);
}

// MARK: - Usage Example (Swift Side)

/*
// In your Renderer.swift:

struct MakeupUniforms {
    var lipstickColor: simd_float4
    var blushColor: simd_float4
    var eyeshadowColor: simd_float4
    var lipstickOpacity: Float
    var blushIntensity: Float
    var makeupMode: Int32
}

// When rendering:
var uniforms = MakeupUniforms(
    lipstickColor: simd_float4(0.85, 0.2, 0.2, 1.0),  // Red lipstick
    blushColor: simd_float4(0.95, 0.6, 0.6, 1.0),     // Pink blush
    eyeshadowColor: simd_float4(0.7, 0.5, 0.4, 1.0),  // Brown eyeshadow
    lipstickOpacity: 0.8,
    blushIntensity: 0.5,
    makeupMode: 1
)

renderEncoder.setFragmentBytes(
    &uniforms,
    length: MemoryLayout<MakeupUniforms>.stride,
    index: 0
)
*/

// MARK: - Testing Strategy

/*
1. Start with wireframe shader to verify face mesh renders
2. Use UV debug shader to visualize texture coordinates
3. Implement basic fragment shader with solid colors
4. Add region detection (lips, cheeks)
5. Fine-tune UV coordinate ranges
6. Add lighting and blending
7. Optimize performance
*/

// MARK: - Performance Notes

/*
- Keep fragment shader simple - runs millions of times per frame
- Avoid complex math in per-pixel calculations
- Precompute values in vertex shader when possible
- Use texture lookups for complex makeup patterns (future enhancement)
- Profile with Metal System Trace in Instruments
*/

// MARK: - Future Enhancements

/*
1. Texture-based makeup application (use actual lipstick/blush textures)
2. Blend modes (multiply, screen, overlay) for realistic effects
3. Specular highlights for glossy finishes
4. Ambient occlusion for depth
5. Edge detection for precise lip boundaries
6. Dynamic color adjustment based on skin tone
7. Shimmer/glitter effects using noise functions
*/
