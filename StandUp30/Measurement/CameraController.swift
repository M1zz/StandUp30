import AVFoundation
import Vision

/// Owns the capture session and runs body pose detection on every frame, fully on device.
///
/// `@unchecked Sendable`: configuration state is only touched on `sessionQueue`,
/// and the pose request only on `videoQueue`.
final class CameraController: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    let session = AVCaptureSession()

    /// Every processed frame in capture order, including frames where no person was found.
    /// Single consumer. If the consumer stalls, the oldest frames are dropped.
    let poses: AsyncStream<PoseFrame>

    private let continuation: AsyncStream<PoseFrame>.Continuation
    private let sessionQueue = DispatchQueue(label: "standup30.camera.session")
    private let videoQueue = DispatchQueue(label: "standup30.camera.video", qos: .userInteractive)
    private let poseRequest = VNDetectHumanBodyPoseRequest()
    private var isConfigured = false

    private static let visionNames: [BodyJoint: VNHumanBodyPoseObservation.JointName] = [
        .nose: .nose,
        .neck: .neck,
        .leftShoulder: .leftShoulder,
        .rightShoulder: .rightShoulder,
        .leftHip: .leftHip,
        .rightHip: .rightHip,
        .leftKnee: .leftKnee,
        .rightKnee: .rightKnee,
        .leftAnkle: .leftAnkle,
        .rightAnkle: .rightAnkle,
    ]

    override init() {
        (poses, continuation) = AsyncStream.makeStream(of: PoseFrame.self, bufferingPolicy: .bufferingNewest(30))
        super.init()
    }

    static func requestAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .video)
        default:
            return false
        }
    }

    func start() {
        sessionQueue.async { [self] in
            if !isConfigured { configure() }
            if isConfigured && !session.isRunning { session.startRunning() }
        }
    }

    func stop() {
        sessionQueue.async { [self] in
            if session.isRunning { session.stopRunning() }
        }
    }

    private func configure() {
        session.beginConfiguration()
        defer { session.commitConfiguration() }

        // 720p is plenty for pose detection and keeps the frame rate high on older phones.
        if session.canSetSessionPreset(.hd1280x720) {
            session.sessionPreset = .hd1280x720
        }

        guard
            let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
            let input = try? AVCaptureDeviceInput(device: device),
            session.canAddInput(input)
        else { return }
        session.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
        ]
        output.setSampleBufferDelegate(self, queue: videoQueue)
        guard session.canAddOutput(output) else { return }
        session.addOutput(output)

        if let connection = output.connection(with: .video) {
            // Deliver portrait, mirrored frames so joint positions line up with the front-camera preview.
            if connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = true
            }
        }

        isConfigured = true
    }

    // MARK: - AVCaptureVideoDataOutputSampleBufferDelegate

    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds
        let size = CGSize(width: CVPixelBufferGetWidth(pixelBuffer),
                          height: CVPixelBufferGetHeight(pixelBuffer))

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up)
        try? handler.perform([poseRequest])

        // When several people are in frame, track the one with the most visible joints.
        let candidates = (poseRequest.results ?? []).map(Self.joints(of:))
        let main = candidates.max { $0.count < $1.count } ?? [:]
        continuation.yield(PoseFrame(timestamp: timestamp, imageSize: size, joints: main))
    }

    private static func joints(of observation: VNHumanBodyPoseObservation) -> [BodyJoint: JointSample] {
        guard let recognized = try? observation.recognizedPoints(.all) else { return [:] }
        var joints: [BodyJoint: JointSample] = [:]
        for (joint, name) in visionNames {
            guard let point = recognized[name], point.confidence > 0.1 else { continue }
            joints[joint] = JointSample(point: point.location, confidence: point.confidence)
        }
        return joints
    }
}
