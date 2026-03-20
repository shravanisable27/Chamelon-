import SwiftUI
import ARKit
import RealityKit
import Combine
import CoreImage
import CoreImage.CIFilterBuiltins
import AVFoundation


class ChameleonPositionPublisher: ObservableObject {
    @Published var screenPosition: CGPoint = CGPoint(x: 200, y: 300)
    @Published var tintColor: UIColor = .clear
    @Published var isMoving: Bool = false
}


final class FrontCameraBuffer: @unchecked Sendable {
    private let lock = NSLock()
    private var _buffer: CVPixelBuffer?
    var latest: CVPixelBuffer? { lock.withLock { _buffer } }
    func update(_ b: CVPixelBuffer) { lock.withLock { _buffer = b } }
    func clear()                    { lock.withLock { _buffer = nil } }
}


struct ARCameraView: UIViewRepresentable {
    @ObservedObject var viewModel: ColorFeelViewModel
    let activeMode: ARMode
    let colorblindType: ColorblindType
    let huntTarget: ColorEmotionData?
    let onHuntSuccess: (() -> Void)?
    @ObservedObject var chameleonPublisher: ChameleonPositionPublisher
    let zoomFactor: CGFloat
    let isUsingFrontCamera: Bool

    init(viewModel: ColorFeelViewModel,
         activeMode: ARMode,
         colorblindType: ColorblindType,
         huntTarget: ColorEmotionData?,
         onHuntSuccess: (() -> Void)?,
         chameleonPublisher: ChameleonPositionPublisher = ChameleonPositionPublisher(),
         zoomFactor: CGFloat = 1.0,
         isUsingFrontCamera: Bool = false) {
        self.viewModel          = viewModel
        self.activeMode         = activeMode
        self.colorblindType     = colorblindType
        self.huntTarget         = huntTarget
        self.onHuntSuccess      = onHuntSuccess
        self.chameleonPublisher = chameleonPublisher
        self.zoomFactor         = zoomFactor
        self.isUsingFrontCamera = isUsingFrontCamera
    }

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        guard ARWorldTrackingConfiguration.isSupported else { return arView }

        arView.renderOptions = [.disableMotionBlur, .disableDepthOfField]

        if isUsingFrontCamera {
            context.coordinator.setupFrontCamera(in: arView)
        } else {
            let config = ARWorldTrackingConfiguration()
            config.planeDetection = [.horizontal, .vertical]
            arView.session.run(config)
        }

        context.coordinator.setupScene(arView: arView)
        context.coordinator.arView = arView
        context.coordinator.chameleonPublisher = chameleonPublisher

        let tapGesture = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleTap(_:))
        )
        arView.addGestureRecognizer(tapGesture)

        let pinchGesture = UIPinchGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handlePinch(_:))
        )
        arView.addGestureRecognizer(pinchGesture)

        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) {
        context.coordinator.activeMode         = activeMode
        context.coordinator.colorblindType     = colorblindType
        context.coordinator.huntTarget         = huntTarget
        context.coordinator.onHuntSuccess      = onHuntSuccess
        context.coordinator.chameleonPublisher = chameleonPublisher
        context.coordinator.updateColorblindOverlay()
        context.coordinator.updateReticle()


        let wantedZoom = zoomFactor
        if abs(context.coordinator.lastAppliedZoom - wantedZoom) > 0.001 {
            context.coordinator.lastAppliedZoom = wantedZoom
            context.coordinator.applyZoom(wantedZoom)
        }

        if context.coordinator.currentlyUsingFrontCamera != isUsingFrontCamera,
           !context.coordinator.isSwitchingCamera {
            context.coordinator.currentlyUsingFrontCamera = isUsingFrontCamera
            context.coordinator.isSwitchingCamera = true
            if isUsingFrontCamera {
                context.coordinator.setupFrontCamera(in: uiView)
            } else {
                context.coordinator.teardownFrontCamera(restoringARView: uiView)
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel, activeMode: activeMode,
                    colorblindType: colorblindType, huntTarget: huntTarget,
                    onHuntSuccess: onHuntSuccess,
                    chameleonPublisher: chameleonPublisher,
                    isUsingFrontCamera: isUsingFrontCamera)
    }


    @MainActor
    class Coordinator: NSObject, @MainActor ARSessionDelegate {
        var viewModel: ColorFeelViewModel
        var arView: ARView?
        var cancellables = Set<AnyCancellable>()
        var chameleonPublisher: ChameleonPositionPublisher

        var activeMode: ARMode
        var colorblindType: ColorblindType
        var huntTarget: ColorEmotionData?
        var onHuntSuccess: (() -> Void)?
        private var huntFound = false

        // Highlight overlay
        var outerRing: UIView?
        var innerFill: UIView?
        var lastCameraTransform: simd_float4x4?
        var innerFillVisible: Bool = false

        // Hunt reticle
        var huntReticle: UIView?
        var huntPulseLayer: CAShapeLayer?

        // Colorblind overlay
        var cbOverlayView: UIImageView?
        var ciContext = CIContext(options: [.useSoftwareRenderer: false])

        // Chameleon
        var chameleonEntity: ModelEntity?
        var chameleonAnchor: AnchorEntity?
        var chameleonWorldTarget: SIMD3<Float>?
        var chameleonProjectionTimer: Timer?
        private var smoothedScreenPos: CGPoint = CGPoint(x: 200, y: 300)
        private var bobTimer: Timer?
        private var bobPhase: Float = 0

        // Timers
        var motionTimer: Timer?
        var auraTimer: Timer?
        var huntCheckTimer: Timer?

        // Camera control
        var frontCaptureSession: AVCaptureSession?
        var frontPreviewLayer: AVCaptureVideoPreviewLayer?
        var frontCameraContainerView: UIView?
        var isSwitchingCamera: Bool = false
        var activeVideoDevice: AVCaptureDevice?
        var currentlyUsingFrontCamera: Bool
        private var baseZoomFactor: CGFloat = 1.0

 
        var lastAppliedZoom: CGFloat = 1.0


        let frontCameraBuffer = FrontCameraBuffer()
        private var frontVideoOutput: AVCaptureVideoDataOutput?

        init(viewModel: ColorFeelViewModel, activeMode: ARMode,
             colorblindType: ColorblindType, huntTarget: ColorEmotionData?,
             onHuntSuccess: (() -> Void)?,
             chameleonPublisher: ChameleonPositionPublisher,
             isUsingFrontCamera: Bool = false) {
            self.viewModel                 = viewModel
            self.activeMode                = activeMode
            self.colorblindType            = colorblindType
            self.huntTarget                = huntTarget
            self.onHuntSuccess             = onHuntSuccess
            self.chameleonPublisher        = chameleonPublisher
            self.currentlyUsingFrontCamera = isUsingFrontCamera
        }


        private static let cameraQueue = DispatchQueue(label: "com.chameleon.cameraSwitch", qos: .userInitiated)

        func setupFrontCamera(in arView: ARView) {
            clearFrontCameraState()


            guard ARFaceTrackingConfiguration.isSupported else {
                isSwitchingCamera = false
                return
            }

            let config = ARFaceTrackingConfiguration()
            arView.session.run(config, options: [.resetTracking, .removeExistingAnchors])
            isSwitchingCamera = false
        }

        func teardownFrontCamera(restoringARView arView: ARView? = nil) {
            clearFrontCameraState()
            guard let arView = arView else { isSwitchingCamera = false; return }

            if let container = frontCameraContainerView {
                for v in container.subviews { arView.addSubview(v) }
            }
            arView.isHidden = false
            let config = ARWorldTrackingConfiguration()
            config.planeDetection = [.horizontal, .vertical]
            arView.session.run(config, options: [.resetTracking, .removeExistingAnchors])
            isSwitchingCamera = false
        }

        private func clearFrontCameraState() {
            frontCameraContainerView?.removeFromSuperview()
            frontCameraContainerView = nil
            frontPreviewLayer        = nil
            frontCaptureSession      = nil
            activeVideoDevice        = nil
            frontVideoOutput         = nil
            frontCameraBuffer.clear()
        }


        func applyZoom(_ factor: CGFloat) {
            if currentlyUsingFrontCamera {
                guard let device = activeVideoDevice else { return }
                applyZoomToDevice(device, factor: factor)
            } else {
                guard let device = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                            for: .video,
                                                            position: .back) else { return }
                applyZoomToDevice(device, factor: factor)
            }
        }

        private func applyZoomToDevice(_ device: AVCaptureDevice, factor: CGFloat) {
            let clamped = max(1.0, min(factor, device.activeFormat.videoMaxZoomFactor))
            do {
                try device.lockForConfiguration()
                device.videoZoomFactor = clamped
                device.unlockForConfiguration()
            } catch {}
        }


        @objc func handlePinch(_ sender: UIPinchGestureRecognizer) {
            switch sender.state {
            case .began:
                if currentlyUsingFrontCamera {
                    baseZoomFactor = activeVideoDevice?.videoZoomFactor ?? 1.0
                } else {
                    baseZoomFactor = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                             for: .video,
                                                             position: .back)?.videoZoomFactor ?? 1.0
                }
            case .changed:
                let newFactor = baseZoomFactor * sender.scale
                applyZoom(newFactor)
                lastAppliedZoom = newFactor
                DispatchQueue.main.async { [weak self] in
                    self?.zoomDidChange?(newFactor)
                }
            default:
                break
            }
        }

        var zoomDidChange: ((CGFloat) -> Void)?

        func setupScene(arView: ARView) {
            arView.session.delegate = self

            let worldAnchor = AnchorEntity(world: .zero)
            arView.scene.addAnchor(worldAnchor)
            chameleonAnchor = worldAnchor

            if let modelURL = Bundle.main.url(forResource: "chameleon", withExtension: "usdz") {
                ModelEntity.loadAsync(contentsOf: modelURL)
                    .sink(receiveCompletion: { _ in },
                          receiveValue: { [weak self] entity in
                        guard let self else { return }
                        let model: ModelEntity
                        if let me = entity as? ModelEntity {
                            model = me
                        } else {
                            let container = ModelEntity()
                            container.addChild(entity)
                            model = container
                        }
                        model.scale    = SIMD3(0.3, 0.3, 0.3)
                        model.position = SIMD3(0, -0.5, -1.0)
                        var defaultMat = PhysicallyBasedMaterial()
                        defaultMat.baseColor = .init(tint: UIColor(red: 0.28, green: 0.85, blue: 0.45, alpha: 1.0))
                        defaultMat.roughness = 0.3
                        defaultMat.metallic  = 0.0
                        model.model?.materials = [defaultMat]
                        worldAnchor.addChild(model)
                        self.chameleonEntity = model
                        self.chameleonWorldTarget = model.position
                        self.startChameleonProjectionTimer(arView: arView)
                        print("Chameleon loaded ✓")
                    })
                    .store(in: &cancellables)
            } else {
                print("chameleon.usdz not found")
            }

            createHighlightViews(in: arView)
            createHuntReticle(in: arView)
            createColorblindOverlay(in: arView)
            startMotionTimer()
            startAuraTimer(arView: arView)
            startHuntCheckTimer(arView: arView)

            viewModel.scanSceneHandler = { [weak self] in
                guard let self, let arView = self.arView else { return }
                self.scanScene(arView: arView)
            }
        }


        func moveChameleon(toWorldPosition target: SIMD3<Float>, tintColor: UIColor) {
            guard let entity = chameleonEntity else { return }

            let clamped = clampPosition(target)
            if let current = chameleonWorldTarget,
               simd_distance(current, clamped) < 0.05 { return }
            chameleonWorldTarget = clamped

            chameleonPublisher.isMoving = true
            bobTimer?.invalidate()

            let currentPos = entity.position(relativeTo: nil)
            let distance   = simd_distance(currentPos, clamped)
            let duration   = Double(min(max(distance * 1.2, 0.55), 2.4))

            orientChameleon(from: currentPos, to: clamped)

            var targetTransform         = entity.transform
            targetTransform.translation = clamped
            entity.move(to: targetTransform, relativeTo: nil,
                        duration: duration,
                        timingFunction: .easeInOut)

            applyColorTint(tintColor, to: entity)
            chameleonPublisher.tintColor = tintColor

            DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.12) { [weak self] in
                self?.chameleonPublisher.isMoving = false
                self?.startIdleBob()
            }
        }

        private func clampPosition(_ pos: SIMD3<Float>) -> SIMD3<Float> {
            var p = pos
            let maxRadius: Float = 2.5
            let xzDist = sqrt(p.x * p.x + p.z * p.z)
            if xzDist > maxRadius {
                let scale = maxRadius / xzDist
                p.x *= scale; p.z *= scale
            }
            p.y = min(max(p.y, -1.4), 0.6)
            return p
        }

        private func orientChameleon(from: SIMD3<Float>, to: SIMD3<Float>) {
            guard let entity = chameleonEntity else { return }
            let dir     = to - from
            let flatDir = SIMD3<Float>(dir.x, 0, dir.z)
            guard simd_length(flatDir) > 0.01 else { return }
            let angle   = atan2(flatDir.x, flatDir.z)
            let rot     = simd_quatf(angle: angle, axis: SIMD3(0, 1, 0))
            var t       = entity.transform
            t.rotation  = rot
            entity.move(to: t, relativeTo: nil, duration: 0.35, timingFunction: .easeOut)
        }

        private func startIdleBob() {
            bobTimer?.invalidate()
            guard let entity = chameleonEntity,
                  let base   = chameleonWorldTarget else { return }
            bobPhase = 0
            bobTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] timer in
                guard let self else { timer.invalidate(); return }
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    self.bobPhase += 0.08
                    var t         = entity.transform
                    t.translation = SIMD3(base.x, base.y + sin(self.bobPhase) * 0.012, base.z)
                    entity.transform = t
                }
            }
        }

        private func applyColorTint(_ color: UIColor, to entity: ModelEntity) {
            guard color != .clear else {
                var mat       = PhysicallyBasedMaterial()
                mat.baseColor = .init(tint: UIColor(red: 0.28, green: 0.85, blue: 0.45, alpha: 1.0))
                mat.roughness = 0.3
                mat.metallic  = 0.0
                mat.emissiveColor = .init(color: UIColor(red: 0.05, green: 0.25, blue: 0.1, alpha: 1.0))
                entity.model?.materials = [mat]
                return
            }
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            color.getRed(&r, green: &g, blue: &b, alpha: &a)
            let lum: CGFloat = 0.2126*r + 0.7152*g + 0.0722*b
            let satBoost: CGFloat = 1.8
            var tr = lum + (r - lum) * satBoost
            var tg = lum + (g - lum) * satBoost
            var tb = lum + (b - lum) * satBoost
            let newLum: CGFloat = 0.2126*tr + 0.7152*tg + 0.0722*tb
            if newLum < 0.45 {
                let boost = 0.45 / max(newLum, 0.001)
                tr *= boost; tg *= boost; tb *= boost
            }
            tr = max(0, min(1, tr)); tg = max(0, min(1, tg)); tb = max(0, min(1, tb))
            var mat       = PhysicallyBasedMaterial()
            mat.baseColor = .init(tint: UIColor(red: tr, green: tg, blue: tb, alpha: 1.0))
            mat.roughness = 0.28
            mat.metallic  = 0.0
            mat.emissiveColor = .init(color: UIColor(red: tr*0.15, green: tg*0.15, blue: tb*0.15, alpha: 1.0))
            entity.model?.materials = [mat]
        }

        func startChameleonProjectionTimer(arView: ARView) {
            chameleonProjectionTimer?.invalidate()
            chameleonProjectionTimer = Timer.scheduledTimer(withTimeInterval: 1.0/30.0, repeats: true) { [weak self] _ in
                DispatchQueue.main.async { self?.updateChameleonScreenPosition(arView: arView) }
            }
        }

        private func updateChameleonScreenPosition(arView: ARView) {
            guard let entity = chameleonEntity,
                  let frame  = arView.session.currentFrame else { return }

            let worldPos  = entity.position(relativeTo: nil)
            let headWorld = SIMD3<Float>(worldPos.x, worldPos.y + 0.18, worldPos.z)

            let camera     = frame.camera
            let viewMatrix = camera.viewMatrix(for: .portrait)
            let projMatrix = camera.projectionMatrix(for: .portrait,
                                                      viewportSize: arView.bounds.size,
                                                      zNear: 0.001, zFar: 1000)

            let worldH = SIMD4<Float>(headWorld.x, headWorld.y, headWorld.z, 1)
            let clipH  = projMatrix * viewMatrix * worldH
            guard clipH.w > 0 else { return }

            let ndcX = clipH.x / clipH.w
            let ndcY = clipH.y / clipH.w

            let screenX = CGFloat((ndcX + 1) * 0.5) * arView.bounds.width
            let screenY = CGFloat((1 - (ndcY + 1) * 0.5)) * arView.bounds.height

            let margin: CGFloat = 200
            guard screenX > -margin, screenX < arView.bounds.width  + margin,
                  screenY > -margin, screenY < arView.bounds.height + margin else { return }

            let raw = CGPoint(x: screenX, y: screenY - 100)
            let alpha: CGFloat = 0.18
            smoothedScreenPos = CGPoint(
                x: smoothedScreenPos.x + alpha * (raw.x - smoothedScreenPos.x),
                y: smoothedScreenPos.y + alpha * (raw.y - smoothedScreenPos.y)
            )

            let safePad: CGFloat = 90
            chameleonPublisher.screenPosition = CGPoint(
                x: min(max(smoothedScreenPos.x, safePad), arView.bounds.width  - safePad),
                y: min(max(smoothedScreenPos.y, safePad), arView.bounds.height - safePad)
            )
        }


        func worldPosition(for point: CGPoint, in arView: ARView) -> SIMD3<Float>? {
            let results = arView.raycast(from: point, allowing: .estimatedPlane, alignment: .any)
            if let hit = results.first {
                return SIMD3(hit.worldTransform.columns.3.x,
                             hit.worldTransform.columns.3.y,
                             hit.worldTransform.columns.3.z)
            }
            guard let frame = arView.session.currentFrame else { return nil }
            let cam    = frame.camera.transform
            let fwd    = SIMD3<Float>(-cam.columns.2.x, -cam.columns.2.y, -cam.columns.2.z)
            let right  = SIMD3<Float>( cam.columns.0.x,  cam.columns.0.y,  cam.columns.0.z)
            let up     = SIMD3<Float>( cam.columns.1.x,  cam.columns.1.y,  cam.columns.1.z)
            let norm   = CGPoint(x: point.x / arView.bounds.width, y: point.y / arView.bounds.height)
            let dx     = Float(norm.x - 0.5) * 0.8
            let dy     = Float(0.5 - norm.y) * 0.5
            let origin = SIMD3<Float>(cam.columns.3.x, cam.columns.3.y, cam.columns.3.z)
            return origin + fwd * 1.2 + right * dx + up * dy
        }


        func createColorblindOverlay(in arView: ARView) {
            let iv = UIImageView(frame: arView.bounds)
            iv.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            iv.contentMode = .scaleAspectFill
            iv.isUserInteractionEnabled = false
            iv.alpha = 0
            arView.addSubview(iv)
            cbOverlayView = iv
        }

        func updateColorblindOverlay() {
            UIView.animate(withDuration: 0.35) {
                self.cbOverlayView?.alpha = self.colorblindType == .none ? 0 : 1
            }
        }

        func session(_ session: ARSession, didUpdate frame: ARFrame) {
            guard colorblindType != .none, let overlay = cbOverlayView else { return }
            let pixelBuffer = frame.capturedImage
            let inputImage  = CIImage(cvPixelBuffer: pixelBuffer).oriented(.right)
            guard let filtered = applyColorblindFilter(inputImage) else { return }
            let ctx = ciContext
            DispatchQueue.global(qos: .userInteractive).async {
                guard let cgImage = ctx.createCGImage(filtered, from: filtered.extent) else { return }
                let uiImage = UIImage(cgImage: cgImage)
                DispatchQueue.main.async { overlay.image = uiImage }
            }
        }

        func applyColorblindFilter(_ image: CIImage) -> CIImage? {
            switch colorblindType {
            case .none: return nil
            case .protanopia:
                guard let f = CIFilter(name: "CIColorMatrix") else { return nil }
                f.setValue(image, forKey: kCIInputImageKey)
                f.setValue(CIVector(x: 0.20, y: 0.99, z: 0.01, w: 0), forKey: "inputRVector")
                f.setValue(CIVector(x: 0.20, y: 0.79, z: 0.01, w: 0), forKey: "inputGVector")
                f.setValue(CIVector(x: 0.00, y: 0.04, z: 0.96, w: 0), forKey: "inputBVector")
                f.setValue(CIVector(x: 0, y: 0, z: 0, w: 1),           forKey: "inputAVector")
                return f.outputImage
            case .deuteranopia:
                guard let f = CIFilter(name: "CIColorMatrix") else { return nil }
                f.setValue(image, forKey: kCIInputImageKey)
                f.setValue(CIVector(x: 0.80, y: 0.20, z: 0.00, w: 0), forKey: "inputRVector")
                f.setValue(CIVector(x: 0.26, y: 0.73, z: 0.01, w: 0), forKey: "inputGVector")
                f.setValue(CIVector(x: 0.00, y: 0.14, z: 0.86, w: 0), forKey: "inputBVector")
                f.setValue(CIVector(x: 0, y: 0, z: 0, w: 1),           forKey: "inputAVector")
                return f.outputImage
            case .tritanopia:
                guard let f = CIFilter(name: "CIColorMatrix") else { return nil }
                f.setValue(image, forKey: kCIInputImageKey)
                f.setValue(CIVector(x: 0.95, y: 0.05, z: 0.00, w: 0), forKey: "inputRVector")
                f.setValue(CIVector(x: 0.00, y: 0.43, z: 0.57, w: 0), forKey: "inputGVector")
                f.setValue(CIVector(x: 0.00, y: 0.48, z: 0.52, w: 0), forKey: "inputBVector")
                f.setValue(CIVector(x: 0, y: 0, z: 0, w: 1),           forKey: "inputAVector")
                return f.outputImage
            case .achromatopsia:
                guard let f = CIFilter(name: "CIColorMatrix") else { return nil }
                f.setValue(image, forKey: kCIInputImageKey)
                let lum = CIVector(x: 0.2126, y: 0.7152, z: 0.0722, w: 0)
                f.setValue(lum, forKey: "inputRVector")
                f.setValue(lum, forKey: "inputGVector")
                f.setValue(lum, forKey: "inputBVector")
                f.setValue(CIVector(x: 0, y: 0, z: 0, w: 1), forKey: "inputAVector")
                return f.outputImage
            }
        }


        func createHuntReticle(in arView: ARView) {
            let size: CGFloat = 64
            let centre = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)
            let container = UIView(frame: CGRect(x: 0, y: 0, width: size, height: size))
            container.center = centre
            container.isUserInteractionEnabled = false
            container.isHidden = true
            container.autoresizingMask = [.flexibleLeftMargin,  .flexibleRightMargin,
                                           .flexibleTopMargin,   .flexibleBottomMargin]
            let pulse = CAShapeLayer()
            pulse.path        = UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: size, height: size)).cgPath
            pulse.fillColor   = UIColor.clear.cgColor
            pulse.strokeColor = UIColor.white.cgColor
            pulse.lineWidth   = 3
            container.layer.addSublayer(pulse)
            let cross = UIView(frame: container.bounds)
            cross.backgroundColor = .clear
            let hLine = UIView(frame: CGRect(x: size*0.2, y: size/2-1, width: size*0.6, height: 2))
            hLine.backgroundColor = .white
            let vLine = UIView(frame: CGRect(x: size/2-1, y: size*0.2, width: 2, height: size*0.6))
            vLine.backgroundColor = .white
            cross.addSubview(hLine); cross.addSubview(vLine)
            container.addSubview(cross)
            arView.addSubview(container)
            huntReticle    = container
            huntPulseLayer = pulse
            startReticlePulse()
        }

        func startReticlePulse() {
            guard let pulse = huntPulseLayer else { return }
            let anim = CABasicAnimation(keyPath: "opacity")
            anim.fromValue   = 1.0; anim.toValue = 0.25
            anim.duration    = 0.85; anim.autoreverses = true
            anim.repeatCount = .infinity
            pulse.add(anim, forKey: "pulse")
        }

        func updateReticle() {
            guard let reticle = huntReticle else { return }
            let shouldShow = (huntTarget != nil && activeMode == .tap)
            reticle.isHidden = !shouldShow
            if shouldShow { startReticlePulse() }
            else { huntPulseLayer?.removeAllAnimations(); huntFound = false }
            if activeMode == .readRoom {
                outerRing?.isHidden = true
                innerFill?.isHidden = true
                innerFillVisible = false
            }
        }

        func flashReticleSuccess() {
            guard let pulse = huntPulseLayer else { return }
            pulse.removeAllAnimations()
            UIView.animate(withDuration: 0.15) {
                self.huntReticle?.transform = CGAffineTransform(scaleX: 1.4, y: 1.4)
            }
            pulse.strokeColor = UIColor(red: 0.15, green: 0.88, blue: 0.45, alpha: 1).cgColor
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                UIView.animate(withDuration: 0.3) { self.huntReticle?.transform = .identity }
                pulse.strokeColor = UIColor.white.cgColor
                self.startReticlePulse()
            }
        }


        func startHuntCheckTimer(arView: ARView) {
            huntCheckTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
                DispatchQueue.main.async { self?.checkHuntMatch(arView: arView) }
            }
        }

        func checkHuntMatch(arView: ARView) {
            guard activeMode == .tap,
                  let target = huntTarget,
                  !huntFound else { return }
            let centre = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)

            let sampledColor: UIColor
            if currentlyUsingFrontCamera {
                sampledColor = sampleColorFromFrontCamera(at: centre, viewSize: arView.bounds.size) ?? .gray
            } else {
                guard let frame = arView.session.currentFrame else { return }
                sampledColor = getColorAt(point: centre, frame: frame, viewSize: arView.bounds.size)
            }

            let detectedData = ColorIntelligence.analyze(color: sampledColor)
            if detectedData.colorName == target.colorName {
                huntFound = true
                flashReticleSuccess()
                ColorSoundEngine.shared.playHuntSuccess()
                onHuntSuccess?()
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { self.huntFound = false }
            }
        }


        func scanScene(arView: ARView) {

             if currentlyUsingFrontCamera {
                 guard let pixelBuffer = frontCameraBuffer.latest else {
                     viewModel.isReadingRoom = false; return
                 }
                 let viewSize = arView.bounds.size
                 DispatchQueue.global(qos: .userInitiated).async { [pixelBuffer] in
                     let mood = SceneMoodIntelligence.analyzeScene(
                         pixelBuffer: pixelBuffer,
                         displayTransform: .identity,
                         viewSize: viewSize)
                     DispatchQueue.main.async { [weak self] in self?.viewModel.sceneDidRead(mood) }
                 }
                 return
             }
            
            
            guard let frame = arView.session.currentFrame else {
                viewModel.isReadingRoom = false; return
            }
            let pixelBuffer  = frame.capturedImage
            CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
            let width        = CVPixelBufferGetWidth(pixelBuffer)
            let height       = CVPixelBufferGetHeight(pixelBuffer)
            let bytesPerRow  = CVPixelBufferGetBytesPerRow(pixelBuffer)
            let byteCount    = height * bytesPerRow
            let pixelData: Data
            if let base = CVPixelBufferGetBaseAddress(pixelBuffer) {
                pixelData = Data(bytes: base, count: byteCount)
            } else {
                CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly)
                viewModel.isReadingRoom = false; return
            }
            CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly)
            let displayTransform = frame.displayTransform(for: .portrait, viewportSize: arView.bounds.size)
            let viewSize = arView.bounds.size
            DispatchQueue.global(qos: .userInitiated).async {
                var newBuffer: CVPixelBuffer?
                pixelData.withUnsafeBytes { ptr in
                    guard let baseAddr = ptr.baseAddress else { return }
                    CVPixelBufferCreateWithBytes(nil, width, height,
                        kCVPixelFormatType_32BGRA,
                        UnsafeMutableRawPointer(mutating: baseAddr),
                        bytesPerRow, nil, nil, nil, &newBuffer)
                }
                let mood: SceneMood
                if let buffer = newBuffer {
                    mood = SceneMoodIntelligence.analyzeScene(
                        pixelBuffer: buffer, displayTransform: displayTransform, viewSize: viewSize)
                } else {
                    mood = SceneMoodIntelligence.fallbackMood()
                }
                DispatchQueue.main.async { [weak self] in self?.viewModel.sceneDidRead(mood) }
            }
        }


        func createHighlightViews(in arView: ARView) {
            let size: CGFloat = 72
            let ring = UIView(frame: CGRect(x: 0, y: 0, width: size, height: size))
            ring.layer.cornerRadius = size / 2
            ring.layer.borderWidth  = 5
            ring.layer.borderColor  = UIColor.white.cgColor
            ring.backgroundColor    = .clear
            ring.isHidden = true; ring.isUserInteractionEnabled = false
            arView.addSubview(ring); outerRing = ring

            let innerSize: CGFloat = size - 16
            let fill = UIView(frame: CGRect(x: 0, y: 0, width: innerSize, height: innerSize))
            fill.layer.cornerRadius = innerSize / 2
            fill.backgroundColor    = .white
            fill.isHidden = true; fill.isUserInteractionEnabled = false
            arView.addSubview(fill); innerFill = fill
        }

        func placeHighlight(at point: CGPoint, color: UIColor) {
            guard let ring = outerRing, let fill = innerFill else { return }
            ring.center = point; ring.layer.borderColor = color.cgColor
            ring.isHidden = false; ring.alpha = 1.0
            fill.center = point; fill.backgroundColor = color
            fill.isHidden = false; fill.alpha = 1.0
            fill.transform = CGAffineTransform(scaleX: 0.3, y: 0.3)
            UIView.animate(withDuration: 0.3, delay: 0,
                           usingSpringWithDamping: 0.6, initialSpringVelocity: 0.8,
                           options: .curveEaseOut) { fill.transform = .identity }
            innerFillVisible = true
        }

        func fadeInnerFill() {
            guard innerFillVisible, let fill = innerFill else { return }
            innerFillVisible = false
            UIView.animate(withDuration: 0.4) { fill.alpha = 0 } completion: { _ in fill.isHidden = true }
        }


        func startMotionTimer() {
            motionTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
                DispatchQueue.main.async { self?.checkCameraMovement() }
            }
        }

        func checkCameraMovement() {
            guard let arView = arView,
                  let currentTransform = arView.session.currentFrame?.camera.transform else { return }
            if let last = lastCameraTransform {
                let lastPos = SIMD3<Float>(last.columns.3.x, last.columns.3.y, last.columns.3.z)
                let currPos = SIMD3<Float>(currentTransform.columns.3.x, currentTransform.columns.3.y, currentTransform.columns.3.z)
                let lastFwd = SIMD3<Float>(last.columns.2.x, last.columns.2.y, last.columns.2.z)
                let currFwd = SIMD3<Float>(currentTransform.columns.2.x, currentTransform.columns.2.y, currentTransform.columns.2.z)
                if (simd_distance(lastPos, currPos) > 0.002 || simd_distance(lastFwd, currFwd) > 0.005) && innerFillVisible {
                    fadeInnerFill()
                }
            }
            lastCameraTransform = currentTransform
        }
        
        func startAuraTimer(arView: ARView) {
            auraTimer = Timer.scheduledTimer(withTimeInterval: 0.6, repeats: true) { [weak self] _ in
                DispatchQueue.main.async { self?.sampleCentreForAura(arView: arView) }
            }
        }

        func sampleCentreForAura(arView: ARView) {
            let centre = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)
            if currentlyUsingFrontCamera {
                if let color = sampleColorFromFrontCamera(at: centre, viewSize: arView.bounds.size) {
                    viewModel.auraDidUpdate(data: ColorIntelligence.analyze(color: color))
                }
                return
            }
            guard let frame = arView.session.currentFrame else { return }
            let color = getColorAt(point: centre, frame: frame, viewSize: arView.bounds.size)
            viewModel.auraDidUpdate(data: ColorIntelligence.analyze(color: color))
        }



        @objc func handleTap(_ sender: UITapGestureRecognizer) {
            guard activeMode == .tap, let arView = arView else { return }
            let tapLocation = sender.location(in: arView)

            let color: UIColor
            if currentlyUsingFrontCamera {
                color = sampleColorFromFrontCamera(at: tapLocation, viewSize: arView.bounds.size) ?? .gray
            } else {
                guard let frame = arView.session.currentFrame else { return }
                color = getColorAt(point: tapLocation, frame: frame, viewSize: arView.bounds.size)
                lastCameraTransform = frame.camera.transform
            }

            placeHighlight(at: tapLocation, color: color)
            let data = ColorIntelligence.analyze(color: color)
            viewModel.robotDidArrive(at: data)
            ColorSoundEngine.shared.play(for: data)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()

            if !currentlyUsingFrontCamera,
               let worldPos = worldPosition(for: tapLocation, in: arView) {
                moveChameleon(toWorldPosition: worldPos, tintColor: color)
            }
        }


        func getColorAt(point: CGPoint, frame: ARFrame, viewSize: CGSize) -> UIColor {
            let pixelBuffer     = frame.capturedImage
            let ciImage         = CIImage(cvPixelBuffer: pixelBuffer)
            let transform       = frame.displayTransform(for: .portrait, viewportSize: viewSize)
            let normalizedPoint = CGPoint(x: point.x / viewSize.width, y: point.y / viewSize.height)
            let imagePoint      = normalizedPoint.applying(transform.inverted())
            let x               = imagePoint.x * ciImage.extent.width
            let y               = (1.0 - imagePoint.y) * ciImage.extent.height
            let sampleSize: CGFloat = 5
            let cropRect = CGRect(x: max(0, x - sampleSize/2), y: max(0, y - sampleSize/2),
                                  width: sampleSize, height: sampleSize)
            let cropped   = ciImage.cropped(to: cropRect)
            let extentVec = CIVector(x: cropped.extent.origin.x, y: cropped.extent.origin.y,
                                     z: cropped.extent.size.width, w: cropped.extent.size.height)
            guard let filter = CIFilter(name: "CIAreaAverage",
                                        parameters: [kCIInputImageKey: cropped,
                                                     kCIInputExtentKey: extentVec]),
                  let output = filter.outputImage else { return .gray }
            var bitmap = [UInt8](repeating: 0, count: 4)
            ciContext.render(output, toBitmap: &bitmap, rowBytes: 4,
                             bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                             format: .RGBA8, colorSpace: nil)
            return UIColor(red:   CGFloat(bitmap[0])/255,
                           green: CGFloat(bitmap[1])/255,
                           blue:  CGFloat(bitmap[2])/255,
                           alpha: 1)
        }

        func sampleColorFromFrontCamera(at point: CGPoint, viewSize: CGSize) -> UIColor? {
            guard let arView = arView,
                  let frame  = arView.session.currentFrame else { return nil }
            let flippedPoint = CGPoint(x: viewSize.width - point.x, y: point.y)
            return getColorAt(point: flippedPoint, frame: frame, viewSize: viewSize)
        }
    }
}


extension ARCameraView.Coordinator: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(_ output: AVCaptureOutput,
                                   didOutput sampleBuffer: CMSampleBuffer,
                                   from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        frontCameraBuffer.update(pixelBuffer)
    }
}
