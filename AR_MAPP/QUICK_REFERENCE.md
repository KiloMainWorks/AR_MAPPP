# Quick Reference Card - AR Makeup MVP

## 📁 File Structure Overview

```
AR_MAPP/
├── ViewController.swift ✅        # Main AR view controller (UPDATED)
├── Renderer.swift                 # Metal rendering engine (NEEDS UPDATE)
├── Shaders.metal                  # Metal shaders (NEEDS CREATION)
├── FaceAnalyzer.swift ✅          # ML integration (READY)
├── MakeupStyle.swift ✅           # Data models (READY)
├── APIClient.swift ✅             # Backend API (READY)
│
├── 📖 Documentation
│   ├── README_START_HERE.md ✅      # Start here!
│   ├── MVP_PLAN.md ✅               # 8-12 week plan
│   ├── RENDERER_UPDATE_GUIDE.md ✅  # How to update Renderer
│   └── MakeupShaderReference.metal ✅ # Shader examples
```

---

## ⚡ Quick Commands

### Build and Run
```bash
# Must test on physical device (face tracking requires TrueDepth camera)
1. Connect iPhone X or newer
2. Select device in Xcode
3. Cmd+R to build and run
```

### Check Face Tracking
```swift
// In console, you should see:
✅ Face detected!
// Every time a face is found
```

### Toggle Debug Logs
```swift
// In ViewController.swift, search for print() statements
// Uncomment to see detailed tracking info
```

---

## 🎯 Critical Code Snippets

### Apply Makeup Style
```swift
// In your renderer or view controller
currentMakeupStyle = MakeupStyle.presets[1] // Bold Red
renderer.updateMakeupStyle(currentMakeupStyle)
```

### Get Skin Tone
```swift
let analyzer = FaceAnalyzer()
analyzer.analyzeFace(anchor: faceAnchor, image: frame.capturedImage)

if let skinTone = analyzer.currentSkinTone {
    print("Detected: \(skinTone.rawValue)")
}
```

### Fetch Recommendations
```swift
let recommendations = SimpleMakeupRecommender.recommend(for: .medium)
// Returns array of MakeupRecommendation

// Or from backend (when available):
let request = APIClient.RecommendationRequest(
    userId: "user123",
    skinTone: "medium",
    preferences: nil
)
let backendRecs = try await APIClient.shared.fetchRecommendations(request: request)
```

---

## 🔧 Common Tasks

### Switch Makeup Look
```swift
// In ViewController.swift
@objc func handleTap(gestureRecognize: UITapGestureRecognizer) {
    currentStyleIndex = (currentStyleIndex + 1) % MakeupStyle.presets.count
    let newStyle = MakeupStyle.presets[currentStyleIndex]
    renderer.updateMakeup(style: newStyle)
}
```

### Update Renderer Makeup Parameters
```swift
// In Renderer.swift - add this method
func updateMakeup(style: MakeupStyle) {
    currentMakeupUniforms = MakeupUniforms(
        lipstickColor: style.lipstick?.color.simd ?? .zero,
        blushColor: style.blush?.color.simd ?? .zero,
        lipstickOpacity: style.lipstick?.opacity ?? 0.0,
        blushIntensity: style.blush?.intensity ?? 0.0
    )
}
```

### Check Face Tracking State
```swift
// In ViewController
guard let faceAnchor = session.currentFrame?.anchors
    .first(where: { $0 is ARFaceAnchor }) as? ARFaceAnchor else {
    print("No face detected")
    return
}
print("Face is tracked with \(faceAnchor.geometry.vertices.count) vertices")
```

---

## 🐛 Debugging Checklist

### Face Not Detected
- [ ] Using iPhone X or newer?
- [ ] Camera permission granted?
- [ ] Face well-lit and visible?
- [ ] ARFaceTrackingConfiguration.isSupported returns true?

### Makeup Not Showing
- [ ] Renderer using face geometry?
- [ ] Fragment shader returning non-zero color?
- [ ] Blending enabled in pipeline descriptor?
- [ ] Texture coordinates in correct range?

### Low Frame Rate
- [ ] Check Metal System Trace in Instruments
- [ ] Simplify fragment shader calculations
- [ ] Reduce polygon count if using custom mesh
- [ ] Profile on oldest supported device (iPhone X)

### App Crashes
- [ ] Check face tracking delegate methods
- [ ] Ensure Metal device is valid
- [ ] Verify shader compilation (check build log)
- [ ] Guard against nil face anchors

---

## 📊 Performance Targets

| Metric | Target | How to Check |
|--------|--------|--------------|
| FPS | 30+ | Metal HUD or Instruments |
| ML Inference | <100ms | Profile with Instruments |
| App Launch | <3s | Time Profiler |
| Memory | <200MB | Memory profiler |
| Battery | <10%/hour | Energy Log |

---

## 🎨 Preset Makeup Looks

```swift
MakeupStyle.presets[0] // Natural - Nude lipstick, light blush
MakeupStyle.presets[1] // Bold Red - Red lipstick, rose blush
MakeupStyle.presets[2] // Soft Berry - Berry lipstick, rose blush
MakeupStyle.presets[3] // No Makeup - All effects off
```

---

## 🔑 Key Classes & Methods

### ViewController
- `viewWillAppear()` - Starts AR session
- `session(_:didUpdate:)` - Face tracking updates (60 FPS)
- `session(_:didAdd:)` - New face detected
- `handleTap()` - User interaction

### Renderer
- `update()` - Main render loop (calls drawFaceMesh)
- `drawFaceMesh()` - Renders face with makeup
- `updateFaceMesh(from:)` - Updates geometry from ARKit

### FaceAnalyzer
- `analyzeFace(anchor:image:)` - Runs ML inference
- `currentSkinTone` - Latest detected skin tone
- `faceFeatures` - Geometric data (blend shapes, etc.)

### MakeupStyle
- `.presets` - Built-in makeup looks
- `LipstickStyle`, `BlushStyle`, etc. - Component styles

---

## 🚀 Git Workflow

```bash
# Feature branches
git checkout -b feature/lipstick-rendering
# ... make changes ...
git commit -m "Add lipstick overlay shader"
git push origin feature/lipstick-rendering

# Create PR for review
```

---

## 📱 Testing Devices Priority

1. **iPhone X** (minimum supported - test here first!)
2. **iPhone 12/13/14** (mid-range, most common)
3. **iPhone 15 Pro** (latest, best performance)

Test on various skin tones:
- Light skin tester
- Medium skin tester
- Dark skin tester

---

## 🎯 This Week's Goals

### Mobile Engineer (You)
- [ ] Update Renderer.swift for face mesh
- [ ] Create basic shaders (wireframe first)
- [ ] Test on device
- [ ] Add lipstick rendering

### ML Engineer
- [ ] Start dataset collection
- [ ] Train initial model
- [ ] Export to Core ML

### Backend Engineer
- [ ] FastAPI setup
- [ ] Database schema
- [ ] Basic endpoints

---

## 💡 Pro Tips

1. **Start Simple**: Wireframe first, then colors, then blending
2. **Profile Early**: Use Instruments from day one
3. **Test on Device**: Simulator doesn't support face tracking
4. **Version Control**: Commit working states frequently
5. **Document Coordinates**: Note which UV ranges map to which face regions

---

## 🆘 Need Help?

### Documentation
- `README_START_HERE.md` - Overview
- `MVP_PLAN.md` - Timeline and tasks
- `RENDERER_UPDATE_GUIDE.md` - Renderer changes
- `MakeupShaderReference.metal` - Shader examples

### Apple Resources
- ARKit Face Tracking Guide
- Metal Shading Language Spec
- Core ML Documentation

### Team Communication
- Daily standup (15 min)
- #mobile Slack channel
- Weekly demo Friday 3pm

---

## ✅ Done When...

### Week 1 Complete
- [x] Face tracking works
- [ ] Face mesh renders (wireframe)
- [ ] Red lipstick shows on lips
- [ ] Runs on device at 30+ FPS

### Week 2 Complete
- [ ] All 4 preset looks work
- [ ] Can switch between looks
- [ ] Blush rendering works
- [ ] ML model integrated (if ready)

---

**Keep this file handy for quick reference!** 📌
