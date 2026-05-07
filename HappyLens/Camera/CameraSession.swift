import AVFoundation
import UIKit
import Combine

// MARK: - Camera Session (AVFoundation wrapper)

final class CameraSession: NSObject, ObservableObject {
    let captureSession = AVCaptureSession()

    private var videoDeviceInput: AVCaptureDeviceInput?
    private let movieOutput     = AVCaptureMovieFileOutput()
    private let photoOutput     = AVCapturePhotoOutput()
    private let sessionQueue    = DispatchQueue(label: "com.happylens.camera.session")

    private var recordingCompletion: ((URL?) -> Void)?
    private var photoCompletion: ((UIImage?) -> Void)?

    // MARK: - Configure

    func configure(front: Bool) async {
        await withCheckedContinuation { continuation in
            sessionQueue.async { [weak self] in
                guard let self else { continuation.resume(); return }
                self.captureSession.beginConfiguration()
                self.captureSession.sessionPreset = .hd1920x1080

                // Remove existing inputs
                self.captureSession.inputs.forEach { self.captureSession.removeInput($0) }
                self.captureSession.outputs.forEach { self.captureSession.removeOutput($0) }

                // Video input
                let position: AVCaptureDevice.Position = front ? .front : .back
                if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
                   let input = try? AVCaptureDeviceInput(device: device),
                   self.captureSession.canAddInput(input) {
                    self.captureSession.addInput(input)
                    self.videoDeviceInput = input
                }

                // Audio input
                if let audioDevice = AVCaptureDevice.default(for: .audio),
                   let audioInput = try? AVCaptureDeviceInput(device: audioDevice),
                   self.captureSession.canAddInput(audioInput) {
                    self.captureSession.addInput(audioInput)
                }

                // Movie output
                if self.captureSession.canAddOutput(self.movieOutput) {
                    self.captureSession.addOutput(self.movieOutput)
                }

                // Photo output
                if self.captureSession.canAddOutput(self.photoOutput) {
                    self.captureSession.addOutput(self.photoOutput)
                }

                self.captureSession.commitConfiguration()
                self.captureSession.startRunning()
                continuation.resume()
            }
        }
    }

    func switchCamera(front: Bool) async {
        await configure(front: front)
    }

    // MARK: - Recording

    func startRecording() {
        guard !movieOutput.isRecording else { return }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mp4")
        movieOutput.startRecording(to: url, recordingDelegate: self)
    }

    func stopRecording(completion: @escaping (URL?) -> Void) {
        recordingCompletion = completion
        if movieOutput.isRecording {
            movieOutput.stopRecording()
        } else {
            completion(nil)
        }
    }

    // MARK: - Photo capture

    func capturePhoto(completion: @escaping (UIImage?) -> Void) {
        photoCompletion = completion
        let settings = AVCapturePhotoSettings()
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    // MARK: - Torch

    func setTorch(on: Bool) {
        guard let device = videoDeviceInput?.device, device.hasTorch else { return }
        try? device.lockForConfiguration()
        device.torchMode = on ? .on : .off
        device.unlockForConfiguration()
    }

    // MARK: - Focus / Exposure

    func focus(at point: CGPoint, in previewLayer: AVCaptureVideoPreviewLayer) {
        let devicePoint = previewLayer.captureDevicePointConverted(fromLayerPoint: point)
        guard let device = videoDeviceInput?.device else { return }
        try? device.lockForConfiguration()
        if device.isFocusPointOfInterestSupported {
            device.focusPointOfInterest = devicePoint
            device.focusMode = .autoFocus
        }
        if device.isExposurePointOfInterestSupported {
            device.exposurePointOfInterest = devicePoint
            device.exposureMode = .autoExpose
        }
        device.unlockForConfiguration()
    }

    func stop() {
        sessionQueue.async { [weak self] in
            self?.captureSession.stopRunning()
        }
    }
}

// MARK: - AVCaptureFileOutputRecordingDelegate

extension CameraSession: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput,
                    didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection],
                    error: Error?) {
        let url = error == nil ? outputFileURL : nil
        DispatchQueue.main.async { [weak self] in
            self?.recordingCompletion?(url)
            self?.recordingCompletion = nil
        }
    }
}

// MARK: - AVCapturePhotoCaptureDelegate

extension CameraSession: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        let image: UIImage? = photo.fileDataRepresentation().flatMap { UIImage(data: $0) }
        DispatchQueue.main.async { [weak self] in
            self?.photoCompletion?(image)
            self?.photoCompletion = nil
        }
    }
}
