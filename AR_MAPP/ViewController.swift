//
//  ViewController.swift
//  AR_MAPP
//
//  Created by Michael  Sostre on 3/11/26.
//

import UIKit
import Metal
import MetalKit
import ARKit

extension MTKView : RenderDestinationProvider {
}

class ViewController: UIViewController, MTKViewDelegate, ARSessionDelegate {
    
    var session: ARSession!
    var renderer: Renderer!
    
    // Face tracking state
    private var currentFaceAnchor: ARFaceAnchor?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Check if face tracking is supported
        guard ARFaceTrackingConfiguration.isSupported else {
            showUnsupportedDeviceAlert()
            return
        }
        
        // Set the view's delegate
        session = ARSession()
        session.delegate = self
        
        // Set the view to use the default device
        if let view = self.view as? MTKView {
            view.device = MTLCreateSystemDefaultDevice()
            view.backgroundColor = UIColor.clear
            view.delegate = self
            
            guard view.device != nil else {
                print("Metal is not supported on this device")
                return
            }
            
            // Configure the renderer to draw to the view
            renderer = Renderer(session: session, metalDevice: view.device!, renderDestination: view)
            
            renderer.drawRectResized(size: view.bounds.size)
        }
        
        // Optional: Add tap gesture for future features (e.g., switching makeup looks)
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap(gestureRecognize:)))
        view.addGestureRecognizer(tapGesture)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        // Create a face tracking configuration
        let configuration = ARFaceTrackingConfiguration()
        
        // Enable light estimation for better makeup rendering
        configuration.isLightEstimationEnabled = true
        
        // Optional: Enable world tracking for hybrid experiences
        // configuration.isWorldTrackingEnabled = true
        
        // Run the view's session
        session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        // Pause the view's session
        session.pause()
    }
    
    @objc
    func handleTap(gestureRecognize: UITapGestureRecognizer) {
        // TODO: Use tap gesture to cycle through makeup looks
        // For MVP: Could switch between different lipstick colors, blush styles, etc.
        print("Tap detected - future: cycle makeup styles")
    }
    
    // MARK: - Helper Methods
    
    private func showUnsupportedDeviceAlert() {
        let alert = UIAlertController(
            title: "Face Tracking Not Supported",
            message: "This device doesn't support face tracking. Face tracking requires an iPhone X or newer with a TrueDepth camera.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    // MARK: - MTKViewDelegate
    
    // Called whenever view changes orientation or layout is changed
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        renderer.drawRectResized(size: size)
    }
    
    // Called whenever the view needs to render
    func draw(in view: MTKView) {
        renderer.update()
    }
    
    // MARK: - ARSessionDelegate
    
    func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
        // Handle newly detected face anchors
        for anchor in anchors {
            if let faceAnchor = anchor as? ARFaceAnchor {
                currentFaceAnchor = faceAnchor
                print("✅ Face detected!")
                // TODO: Trigger skin tone analysis here (call ML model)
            }
        }
    }
    
    func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        // Update face tracking data (called every frame)
        for anchor in anchors {
            if let faceAnchor = anchor as? ARFaceAnchor {
                currentFaceAnchor = faceAnchor
                
                // Access face geometry for makeup rendering
                // faceAnchor.geometry provides vertices and texture coordinates
                // faceAnchor.blendShapes provides 50+ facial expressions
                
                // Example: Detect if user is smiling
                if let smileLeft = faceAnchor.blendShapes[.mouthSmileLeft]?.floatValue,
                   let smileRight = faceAnchor.blendShapes[.mouthSmileRight]?.floatValue {
                    let isSmiling = (smileLeft + smileRight) / 2.0 > 0.5
                    // Could use this for interactive makeup effects
                }
            }
        }
    }
    
    func session(_ session: ARSession, didRemove anchors: [ARAnchor]) {
        // Handle face lost
        for anchor in anchors {
            if anchor is ARFaceAnchor {
                currentFaceAnchor = nil
                print("⚠️ Face tracking lost")
            }
        }
    }
    
    func session(_ session: ARSession, didFailWithError error: Error) {
        // Present an error message to the user
        guard let arError = error as? ARError else { return }
        
        let errorMessage: String
        switch arError.code {
        case .cameraUnauthorized:
            errorMessage = "Camera access is required for AR makeup. Please enable camera access in Settings."
        case .unsupportedConfiguration:
            errorMessage = "This AR configuration is not supported on your device."
        case .sensorFailed:
            errorMessage = "AR sensor failed. Please restart the app."
        default:
            errorMessage = "An AR error occurred: \(error.localizedDescription)"
        }
        
        DispatchQueue.main.async {
            let alert = UIAlertController(title: "AR Error", message: errorMessage, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self.present(alert, animated: true)
        }
    }
    
    func sessionWasInterrupted(_ session: ARSession) {
        // Inform the user that the session has been interrupted
        print("⚠️ AR session interrupted (e.g., phone call, app backgrounded)")
        // TODO: Show overlay or pause makeup rendering
    }
    
    func sessionInterruptionEnded(_ session: ARSession) {
        // Reset tracking and/or remove existing anchors if consistent tracking is required
        print("✅ AR session interruption ended")
        session.run(session.configuration!, options: [.resetTracking, .removeExistingAnchors])
    }
}
