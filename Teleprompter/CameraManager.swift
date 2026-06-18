import AVFoundation
import Photos
import SwiftUI
import UIKit

class CameraManager: NSObject, ObservableObject {
    let session = AVCaptureSession()
    @Published var isSessionReady = false
    @Published var permissionDenied = false

    private let movieOutput = AVCaptureMovieFileOutput()
    private let queue = DispatchQueue(label: "camera.session")
    var onRecordingSaved: (() -> Void)?

    func configure() {
        AVCaptureDevice.requestAccess(for: .video) { [self] granted in
            guard granted else {
                DispatchQueue.main.async { self.permissionDenied = true }
                return
            }
            AVCaptureDevice.requestAccess(for: .audio) { _ in
                self.setupSession()
            }
        }
    }

    private func setupSession() {
        queue.async { [self] in
            session.beginConfiguration()

            if session.canSetSessionPreset(.hd1920x1080) {
                session.sessionPreset = .hd1920x1080
            } else {
                session.sessionPreset = .high
            }

            guard let cam = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
                  let videoIn = try? AVCaptureDeviceInput(device: cam),
                  session.canAddInput(videoIn) else {
                session.commitConfiguration()
                return
            }
            session.addInput(videoIn)

            try? cam.lockForConfiguration()
            if cam.isFocusModeSupported(.continuousAutoFocus) {
                cam.focusMode = .continuousAutoFocus
            }
            if cam.isExposureModeSupported(.continuousAutoExposure) {
                cam.exposureMode = .continuousAutoExposure
            }
            cam.unlockForConfiguration()

            if let mic = AVCaptureDevice.default(for: .audio),
               let audioIn = try? AVCaptureDeviceInput(device: mic),
               session.canAddInput(audioIn) {
                session.addInput(audioIn)
            }

            if session.canAddOutput(movieOutput) {
                session.addOutput(movieOutput)
                if let conn = movieOutput.connection(with: .video) {
                    if conn.isVideoStabilizationSupported {
                        conn.preferredVideoStabilizationMode = .cinematic
                    }
                }
            }

            session.commitConfiguration()
            session.startRunning()

            DispatchQueue.main.async { self.isSessionReady = true }
        }
    }

    func tearDown() {
        queue.async { [self] in
            if session.isRunning { session.stopRunning() }
        }
    }

    func startRecording() {
        guard !movieOutput.isRecording else { return }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mov")
        movieOutput.startRecording(to: url, recordingDelegate: self)
    }

    func stopRecording() {
        guard movieOutput.isRecording else { return }
        movieOutput.stopRecording()
    }
}

extension CameraManager: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput,
                    didFinishRecordingTo url: URL,
                    from connections: [AVCaptureConnection],
                    error: Error?) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                try? FileManager.default.removeItem(at: url)
                return
            }
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
            }) { [weak self] _, _ in
                try? FileManager.default.removeItem(at: url)
                DispatchQueue.main.async { self?.onRecordingSaved?() }
            }
        }
    }
}

// MARK: - Preview UIView

class CameraPreviewUIView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> CameraPreviewUIView {
        let v = CameraPreviewUIView()
        v.previewLayer.session = session
        v.previewLayer.videoGravity = .resizeAspectFill
        return v
    }

    func updateUIView(_ uiView: CameraPreviewUIView, context: Context) {}
}
