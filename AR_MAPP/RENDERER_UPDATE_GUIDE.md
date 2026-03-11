//
//  RENDERER_UPDATE_GUIDE.md
//  Instructions for updating Renderer.swift for face tracking
//

# Updating Renderer for Face Tracking

Your current `Renderer.swift` is set up for ARKit world tracking (placing cubes in 3D space). 
For face tracking makeup AR, you need to:

1. **Remove cube mesh rendering**
2. **Add face geometry rendering**
3. **Create makeup overlay shaders**

---

## Key Changes Needed

### 1. Update `loadAssets()` Method

**CURRENT:** Loads a cube mesh  
**NEW:** Load face geometry from ARFaceAnchor

```swift
// REMOVE this section in loadAssets():
let modelIOVertexDescriptor = MTKModelIOVertexDescriptorFromMetal(geometryVertexDescriptor)
// ... cube loading code ...

// REPLACE WITH: Face geometry will come from ARFaceAnchor at runtime
// No need to load static mesh - ARKit provides it dynamically
```

### 2. Create Face Mesh Buffers Dynamically

Add this new method:

```swift
private var faceMeshVertexBuffer: MTLBuffer?
private var faceMeshIndexBuffer: MTLBuffer?
private var faceMeshTextureCoordinates: MTLBuffer?

func updateFaceMesh(from faceAnchor: ARFaceAnchor) {
    let geometry = faceAnchor.geometry
    
    // Create vertex buffer from face geometry
    let vertices = geometry.vertices
    let vertexCount = geometry.vertices.count
    let vertexBufferSize = vertexCount * MemoryLayout<simd_float3>.stride
    
    faceMeshVertexBuffer = device.makeBuffer(
        bytes: vertices,
        length: vertexBufferSize,
        options: []
    )
    
    // Create index buffer
    let indices = geometry.triangleIndices
    let indexCount = geometry.triangleCount * 3
    let indexBufferSize = indexCount * MemoryLayout<Int16>.stride
    
    faceMeshIndexBuffer = device.makeBuffer(
        bytes: indices,
        length: indexBufferSize,
        options: []
    )
    
    // Texture coordinates (for mapping makeup to face)
    let texCoords = geometry.textureCoordinates
    let texCoordBufferSize = vertexCount * MemoryLayout<simd_float2>.stride
    
    faceMeshTextureCoordinates = device.makeBuffer(
        bytes: texCoords,
        length: texCoordBufferSize,
        options: []
    )
}
```

### 3. Update `updateGameState()`

**CHANGE FROM:**
```swift
func updateGameState() {
    // ... existing code for camera projection ...
    
    // Update anchor uniforms - CURRENTLY for world anchors
    anchorInstanceCount = session.currentFrame?.anchors.count ?? 0
    // ... transformation code for cubes ...
}
```

**CHANGE TO:**
```swift
func updateGameState() {
    guard let currentFrame = session.currentFrame else {
        return
    }
    
    // Update shared uniforms (camera matrices) - KEEP THIS
    updateSharedUniforms(frame: currentFrame)
    
    // Update face anchor if present
    if let faceAnchor = currentFrame.anchors.first(where: { $0 is ARFaceAnchor }) as? ARFaceAnchor {
        updateFaceMesh(from: faceAnchor)
        updateFaceTransform(faceAnchor)
    }
}

private func updateSharedUniforms(frame: ARFrame) {
    let uniforms = sharedUniformBufferAddress.assumingMemoryBound(to: SharedUniforms.self)
    uniforms.pointee.projectionMatrix = frame.camera.projectionMatrix
    uniforms.pointee.viewMatrix = frame.camera.viewMatrix(for: .landscapeRight)
}

private func updateFaceTransform(_ faceAnchor: ARFaceAnchor) {
    let anchorUniforms = anchorUniformBufferAddress.assumingMemoryBound(to: InstanceUniforms.self)
    anchorUniforms.pointee.modelMatrix = faceAnchor.transform
}
```

### 4. Replace `drawAnchorGeometry()` with Face Drawing

**REPLACE:**
```swift
func drawAnchorGeometry(renderEncoder: MTLRenderCommandEncoder) {
    // ... current cube drawing code ...
}
```

**WITH:**
```swift
func drawFaceMesh(renderEncoder: MTLRenderCommandEncoder) {
    guard let vertexBuffer = faceMeshVertexBuffer,
          let indexBuffer = faceMeshIndexBuffer,
          let texCoordBuffer = faceMeshTextureCoordinates else {
        return
    }
    
    renderEncoder.pushDebugGroup("DrawFaceMesh")
    
    // Set pipeline state (you'll create this in loadMetal)
    renderEncoder.setRenderPipelineState(facePipelineState)
    renderEncoder.setDepthStencilState(faceDepthState)
    renderEncoder.setCullMode(.back)
    
    // Set uniforms
    renderEncoder.setVertexBuffer(sharedUniformBuffer, offset: sharedUniformBufferOffset, index: Int(kBufferIndexSharedUniforms.rawValue))
    renderEncoder.setVertexBuffer(anchorUniformBuffer, offset: anchorUniformBufferOffset, index: Int(kBufferIndexInstanceUniforms.rawValue))
    
    // Set face geometry buffers
    renderEncoder.setVertexBuffer(vertexBuffer, offset: 0, index: 0)
    renderEncoder.setVertexBuffer(texCoordBuffer, offset: 0, index: 1)
    
    // TODO: Set makeup parameters (colors, opacity, etc.)
    // var makeupUniforms = MakeupUniforms(lipColor: simd_float4(0.8, 0.2, 0.2, 0.7))
    // renderEncoder.setFragmentBytes(&makeupUniforms, length: MemoryLayout<MakeupUniforms>.stride, index: 2)
    
    // Draw the face mesh
    let indexCount = (faceMeshIndexBuffer?.length ?? 0) / MemoryLayout<Int16>.stride
    renderEncoder.drawIndexedPrimitives(
        type: .triangle,
        indexCount: indexCount,
        indexType: .uint16,
        indexBuffer: indexBuffer,
        indexBufferOffset: 0
    )
    
    renderEncoder.popDebugGroup()
}
```

### 5. Update Pipeline States in `loadMetal()`

**ADD new pipeline for face rendering:**

```swift
// After creating captured image pipeline, ADD:

// Face rendering pipeline
let faceVertexFunction = defaultLibrary.makeFunction(name: "faceVertexTransform")!
let faceFragmentFunction = defaultLibrary.makeFunction(name: "faceFragmentShader")!

let facePipelineDescriptor = MTLRenderPipelineDescriptor()
facePipelineDescriptor.label = "FaceMeshPipeline"
facePipelineDescriptor.vertexFunction = faceVertexFunction
facePipelineDescriptor.fragmentFunction = faceFragmentFunction
facePipelineDescriptor.colorAttachments[0].pixelFormat = renderDestination.colorPixelFormat
facePipelineDescriptor.depthAttachmentPixelFormat = renderDestination.depthStencilPixelFormat

// Enable blending for makeup overlay
facePipelineDescriptor.colorAttachments[0].isBlendingEnabled = true
facePipelineDescriptor.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
facePipelineDescriptor.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
facePipelineDescriptor.colorAttachments[0].rgbBlendOperation = .add

do {
    facePipelineState = try device.makeRenderPipelineState(descriptor: facePipelineDescriptor)
} catch {
    fatalError("Failed to create face pipeline state: \(error)")
}

let faceDepthDescriptor = MTLDepthStencilDescriptor()
faceDepthDescriptor.depthCompareFunction = .less
faceDepthDescriptor.isDepthWriteEnabled = true
faceDepthState = device.makeDepthStencilState(descriptor: faceDepthDescriptor)
```

**ADD new properties to Renderer class:**

```swift
var facePipelineState: MTLRenderPipelineState!
var faceDepthState: MTLDepthStencilState!
```

### 6. Update the `update()` method rendering calls

**CHANGE:**
```swift
drawCapturedImage(renderEncoder: renderEncoder)
drawAnchorGeometry(renderEncoder: renderEncoder)  // REMOVE
```

**TO:**
```swift
drawCapturedImage(renderEncoder: renderEncoder)
drawFaceMesh(renderEncoder: renderEncoder)  // NEW
```

---

## Next Step: Create Shaders

You'll need to create new Metal shader functions in your `.metal` file:

**FILE:** `Shaders.metal`

```metal
// Face vertex shader
vertex ColorInOut faceVertexTransform(
    const device float3* vertices [[buffer(0)]],
    const device float2* texCoords [[buffer(1)]],
    constant SharedUniforms& sharedUniforms [[buffer(2)]],
    constant InstanceUniforms& instanceUniforms [[buffer(3)]],
    uint vid [[vertex_id]])
{
    ColorInOut out;
    
    // Transform vertex to screen space
    float4 worldPosition = instanceUniforms.modelMatrix * float4(vertices[vid], 1.0);
    float4 viewPosition = sharedUniforms.viewMatrix * worldPosition;
    out.position = sharedUniforms.projectionMatrix * viewPosition;
    
    // Pass texture coordinates
    out.texCoord = texCoords[vid];
    
    return out;
}

// Face fragment shader with makeup overlay
fragment float4 faceFragmentShader(
    ColorInOut in [[stage_in]],
    constant MakeupUniforms& makeup [[buffer(0)]])
{
    // TODO: Add logic to determine if this fragment is on lips, cheeks, etc.
    // For MVP, you can use texture coordinate ranges:
    // - Lips: roughly texCoord.y > 0.6 && texCoord.x between 0.3-0.7
    
    float2 texCoord = in.texCoord;
    
    // Simple lip detection (VERY approximate - refine this!)
    bool isLip = (texCoord.y > 0.55 && texCoord.y < 0.75 &&
                  texCoord.x > 0.35 && texCoord.x < 0.65);
    
    if (isLip) {
        // Apply lipstick color
        return makeup.lipColor;
    }
    
    // Return transparent for non-makeup areas
    return float4(0.0, 0.0, 0.0, 0.0);
}
```

**ADD to ShaderTypes.h:**

```c
struct MakeupUniforms {
    simd_float4 lipColor;
    simd_float4 blushColor;
    float lipOpacity;
    float blushOpacity;
};
```

---

## Testing Checklist

- [ ] App builds successfully
- [ ] Face tracking initializes (check console for "✅ Face detected!")
- [ ] Face mesh renders (even if just wireframe at first)
- [ ] Makeup color appears on lips
- [ ] No crashes when face is lost/reacquired
- [ ] Runs at 30+ FPS

---

## Debugging Tips

1. **Start with wireframe rendering** - Use `renderEncoder.setTriangleFillMode(.lines)` to see the face mesh structure
2. **Log texture coordinates** - Print min/max values to understand face UV mapping
3. **Use solid colors first** - Before complex makeup logic, just render solid red on entire face to verify pipeline works
4. **Profile with Instruments** - Check GPU usage and frame rate

---

## Quick Win: Minimal Viable Render

To see SOMETHING working fast:

```swift
// In drawFaceMesh, use this simple approach first:
renderEncoder.setTriangleFillMode(.lines)  // Wireframe
// Draw with a solid color - no makeup logic yet
```

This will show you the face mesh outline, confirming tracking works!

---

## Questions?

Ask your team members or check:
- ARKit Face Tracking Sample Code from Apple
- Metal Best Practices Guide
- WWDC videos on ARKit face tracking
