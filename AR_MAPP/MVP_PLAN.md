# AR Makeup App MVP - Development Plan

**Team Size:** 2-3 developers  
**Timeline:** 8-12 weeks  
**Platform:** iOS (iPhone X+ with TrueDepth camera)

---

## ✅ COMPLETED: Initial Setup

You now have:
1. **Face tracking enabled** - Switched from ARWorldTracking to ARFaceTracking
2. **Core architecture files** created:
   - `FaceAnalyzer.swift` - Handles ML integration and skin tone detection
   - `MakeupStyle.swift` - Data models for makeup styles and recommendations
   - `APIClient.swift` - Backend communication layer
3. **ViewController updated** - Now handles face anchors and provides hooks for makeup rendering

---

## 📋 Week-by-Week Plan

### **Week 1-2: Foundation & Parallel Development**

#### Mobile Engineer (You!)
- [x] Convert to face tracking configuration ✅
- [ ] Update `Renderer.swift` to handle face geometry instead of cubes
- [ ] Create basic lipstick overlay using face geometry
- [ ] Test on physical device (required for face tracking)
- [ ] Implement UI for switching between preset makeup looks

**Key Tasks:**
```swift
// In Renderer.swift, replace cube rendering with face mesh rendering
// 1. Remove cube mesh, load face geometry
// 2. Create new shader for makeup overlay
// 3. Map makeup colors to lip vertices using texture coordinates
```

#### ML/AI Engineer
- [ ] Research existing face detection models (can skip, ARKit does this!)
- [ ] Focus on skin tone classification model
  - Dataset: Monk Skin Tone Scale or similar
  - Model: MobileNetV3 or EfficientNet-Lite
  - Target: <5MB model size
- [ ] Export trained model to Core ML format
- [ ] Document expected input/output format

**Deliverable:** `.mlmodel` file + documentation

#### Backend Engineer
- [ ] Set up FastAPI project structure
- [ ] Design PostgreSQL schema:
  ```sql
  users (id, created_at, skin_tone, preferences)
  saved_looks (id, user_id, name, makeup_data, created_at)
  analytics_events (id, user_id, event_type, metadata, timestamp)
  ```
- [ ] Implement basic user CRUD endpoints
- [ ] Set up Docker containers for local development
- [ ] Create OpenAPI spec document

---

### **Week 3-4: Core Features Integration**

#### Mobile Engineer
- [ ] Integrate Core ML model from ML engineer
- [ ] Update `FaceAnalyzer.swift` with real model inference
- [ ] Implement blush rendering on cheek vertices
- [ ] Add tap gesture to cycle through makeup presets
- [ ] Create simple UI with SwiftUI overlay:
  ```swift
  // MakeupControlsView.swift
  struct MakeupControlsView: View {
      @Binding var selectedLook: MakeupStyle
      var body: some View {
          // Carousel of makeup looks
      }
  }
  ```

#### ML/AI Engineer
- [ ] Fine-tune skin tone model based on mobile feedback
- [ ] Start working on lip detection enhancement (if needed)
- [ ] Create recommendation logic (simple rules-based for MVP)
- [ ] Provide recommendation endpoint logic to backend engineer

#### Backend Engineer
- [ ] Implement `/recommendations` POST endpoint
- [ ] Integrate ML engineer's recommendation logic
- [ ] Set up basic analytics tracking
- [ ] Create `/looks` endpoints (GET, POST, DELETE)
- [ ] Deploy to staging environment (AWS/GCP)

---

### **Week 5-6: Connected Experience**

#### Mobile Engineer
- [ ] Integrate `APIClient.swift` with real backend
- [ ] Implement user authentication (Apple Sign In recommended)
- [ ] Add "Save Look" functionality
- [ ] Add "My Looks" screen to browse saved looks
- [ ] Implement loading states and error handling

#### ML/AI Engineer
- [ ] Collect feedback on recommendations
- [ ] Iterate on model accuracy
- [ ] Optimize model for on-device performance
- [ ] Create model versioning strategy

#### Backend Engineer
- [ ] Implement user authentication (JWT tokens)
- [ ] Add Redis caching for recommendations
- [ ] Set up CloudWatch/logging for monitoring
- [ ] Create admin dashboard for analytics
- [ ] Performance testing and optimization

---

### **Week 7-8: Polish & Testing**

#### All Engineers
- [ ] **Integration testing** - Full end-to-end flows
- [ ] **Performance optimization**
  - Mobile: 60 FPS rendering, battery usage
  - Backend: Response times <200ms
  - ML: Inference time <100ms
- [ ] **Bug fixing** from testing
- [ ] **UI/UX polish**
- [ ] **Accessibility** features (VoiceOver support)

---

### **Week 9-10: Beta Testing**

- [ ] TestFlight build for internal testing
- [ ] Recruit 10-20 beta testers with diverse skin tones
- [ ] Gather feedback through analytics and surveys
- [ ] Fix critical bugs
- [ ] Improve recommendation accuracy based on data

---

### **Week 11-12: Launch Prep**

- [ ] App Store assets (screenshots, video, description)
- [ ] Privacy policy and terms of service
- [ ] Final performance testing
- [ ] Backend scaling prep
- [ ] App Store submission
- [ ] Marketing materials

---

## 🔧 Technical Architecture

### Mobile App Structure (Updated)

```
AR_MAPP/
├── App/
│   ├── AppDelegate.swift
│   └── SceneDelegate.swift (if using)
├── AR/
│   ├── ViewController.swift ✅
│   ├── Renderer.swift (needs update)
│   ├── Shaders.metal (needs update)
│   └── FaceAnalyzer.swift ✅
├── Models/
│   ├── MakeupStyle.swift ✅
│   ├── UserProfile.swift (TODO)
│   └── MLModels/ (Core ML models here)
├── Networking/
│   └── APIClient.swift ✅
├── UI/
│   ├── MakeupControlsView.swift (TODO)
│   ├── SavedLooksView.swift (TODO)
│   └── OnboardingView.swift (TODO)
├── Utils/
│   ├── Extensions.swift
│   └── Constants.swift
└── Resources/
    ├── Assets.xcassets
    └── Info.plist
```

### Backend Structure

```
backend/
├── api/
│   ├── main.py
│   ├── routers/
│   │   ├── users.py
│   │   ├── recommendations.py
│   │   ├── looks.py
│   │   └── analytics.py
│   └── models/
│       ├── database.py
│       └── schemas.py
├── services/
│   ├── recommendation_engine.py
│   └── analytics_service.py
├── requirements.txt
└── tests/
```

### ML Structure

```
ml/
├── models/
│   ├── skin_tone_detection/
│   │   ├── train.py
│   │   ├── evaluate.py
│   │   └── export_coreml.py
│   └── exports/
│       └── SkinToneClassifier.mlmodel
├── datasets/
│   └── skin_tone_dataset/
└── notebooks/
    └── exploration.ipynb
```

---

## 🚨 Critical Integration Points

### 1. ML Model → Mobile App

**Format:** Core ML (.mlmodel)  
**Handoff:** ML engineer uploads to shared storage  
**Integration:** Mobile engineer adds to Xcode project

```swift
// Expected usage in FaceAnalyzer.swift
guard let model = try? SkinToneClassifier(configuration: MLModelConfiguration()) else {
    fatalError("Failed to load model")
}

let input = SkinToneClassifierInput(image: faceImage)
let output = try model.prediction(input: input)
// output.skinTone: String ("light", "medium", "dark", etc.)
```

### 2. Backend API → Mobile App

**Format:** REST API (JSON)  
**Documentation:** OpenAPI/Swagger spec  
**Auth:** JWT tokens or API keys

**Key Endpoints:**
```
POST /auth/login
GET  /users/{id}
POST /recommendations
GET  /looks/user/{id}
POST /looks
POST /analytics/events
```

### 3. ML Recommendation Logic → Backend

**Format:** Python function or microservice  
**Input:** User profile + skin tone  
**Output:** Ranked list of makeup styles

```python
def get_recommendations(skin_tone: str, preferences: dict) -> List[Recommendation]:
    # ML logic here
    pass
```

---

## 📊 MVP Success Metrics

Track these from Day 1:

1. **Technical Performance**
   - Face tracking FPS: >30 FPS
   - Model inference time: <100ms
   - App launch time: <3 seconds
   - Crash-free rate: >99%

2. **User Engagement**
   - Time in AR view per session
   - Number of makeup looks tried
   - Saved looks per user
   - Recommendation acceptance rate

3. **Business Metrics**
   - Daily active users (DAU)
   - Retention (Day 1, Day 7, Day 30)
   - User-generated content (saved looks)

---

## 🎯 MVP Feature Scope

### ✅ Must-Have (Phase 1)

- Real-time face tracking
- 3-4 preset makeup looks
- Lipstick rendering
- Blush rendering
- Skin tone detection (basic)
- Switch between looks via tap gesture
- Works offline (local-only)

### 🔄 Should-Have (Phase 2)

- User accounts
- Save/load custom looks
- Cloud-based recommendations
- Analytics tracking
- More makeup styles (6-8 total)
- Eyeshadow rendering

### 💡 Nice-to-Have (Post-MVP)

- Foundation rendering
- Custom color picker
- Social sharing
- AR photo/video capture
- Product recommendations
- Tutorial mode

---

## 🚀 Next Immediate Steps (This Week)

### Mobile Engineer (Priority Order)

1. **Update Renderer for face mesh** (Critical)
   - Remove cube rendering code
   - Add face geometry rendering
   - Start with basic wireframe to verify it works

2. **Test on physical device**
   - Face tracking requires real iPhone
   - Verify performance

3. **Create simple lipstick shader**
   - Basic color overlay on lip vertices
   - Use preset colors from `MakeupStyle.swift`

4. **Add SwiftUI overlay UI**
   - Display current makeup name
   - Button to cycle looks

### ML Engineer

1. **Confirm Core ML as target format**
2. **Start skin tone dataset collection**
3. **Set up training pipeline**
4. **Target: Working model by end of Week 2**

### Backend Engineer

1. **Set up FastAPI boilerplate**
2. **Create OpenAPI spec**
3. **Share spec with mobile engineer**
4. **Set up local Docker environment**

---

## 💬 Communication Plan

**Daily Standups (15 min)**
- What did you complete yesterday?
- What are you working on today?
- Any blockers?

**Weekly Demos (Friday, 30 min)**
- Show integrated progress
- Discuss next week's priorities
- Adjust timeline if needed

**Slack/Discord Channels**
- `#general` - General discussion
- `#mobile` - iOS development
- `#backend` - API development
- `#ml` - Model training
- `#integrations` - Handoff discussions

---

## 🔐 Important Notes

### Privacy
- All face analysis happens **on-device** (no face images sent to server)
- Only metadata (skin tone category, not actual images) sent to backend
- Required: Privacy policy before launch
- Required: Camera permission prompt with explanation

### Device Requirements
- iPhone X or newer (TrueDepth camera required)
- iOS 15.0+ recommended
- Consider fallback for older devices (static photo analysis?)

### Performance
- ARKit face tracking uses significant battery
- Optimize Metal shaders carefully
- Profile frequently with Instruments
- Test on oldest supported device (iPhone X)

---

## 📚 Resources for Team

### Mobile Engineer
- [ARKit Face Tracking Documentation](https://developer.apple.com/documentation/arkit/arfacetracking)
- [Metal Shading Language Guide](https://developer.apple.com/metal/Metal-Shading-Language-Specification.pdf)
- [Core ML Documentation](https://developer.apple.com/documentation/coreml)

### ML Engineer
- [Core ML Tools Python Package](https://coremltools.readme.io/)
- [Creating a Core ML Model](https://developer.apple.com/documentation/coreml/creating_a_core_ml_model)
- [Monk Skin Tone Scale](https://skintone.google/)

### Backend Engineer
- [FastAPI Documentation](https://fastapi.tiangolo.com/)
- [PostgreSQL Best Practices](https://wiki.postgresql.org/wiki/Don't_Do_This)

---

## 🎉 You're Ready!

You have:
- ✅ Face tracking working
- ✅ Data models defined
- ✅ API client ready
- ✅ Clear development plan

**Next:** Update the Renderer to draw makeup on the face instead of cubes! 🎨

Good luck team! 🚀
