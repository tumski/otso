import AVFoundation
import Foundation

/// Circular buffer for pre-roll audio capture
final class CircularBuffer<T> {
    private var buffer: [T]
    private var writeIndex = 0
    private var isFull = false
    private let capacity: Int

    init(capacity: Int, defaultValue: T) {
        self.capacity = capacity
        self.buffer = Array(repeating: defaultValue, count: capacity)
    }

    func write(_ element: T) {
        buffer[writeIndex] = element
        writeIndex = (writeIndex + 1) % capacity
        if writeIndex == 0 {
            isFull = true
        }
    }

    func write(contentsOf elements: [T]) {
        for element in elements {
            write(element)
        }
    }

    func toArray() -> [T] {
        if isFull {
            // Buffer has wrapped, need to reorder
            return Array(buffer[writeIndex...]) + Array(buffer[..<writeIndex])
        } else {
            // Buffer hasn't filled yet
            return Array(buffer[..<writeIndex])
        }
    }

    func clear() {
        writeIndex = 0
        isFull = false
    }
}

enum AudioCaptureError: Error {
    case permissionDenied
    case engineStartFailed
    case noInputNode
    case conversionFailed
}

actor AudioCaptureService {
    private var audioEngine: AVAudioEngine?
    private var inputNode: AVAudioInputNode?
    private var converter: AVAudioConverter?

    // Pre-roll buffer: 500ms at 16kHz = 8000 samples
    private let preRollSampleCount = 8000
    private var preRollBuffer: CircularBuffer<Float>?

    // Recording state
    private var isRecording = false
    private var recordingData: [Float] = []

    // Tail buffer duration in seconds
    private let tailBufferDuration: TimeInterval = 0.2

    // Target format for WhisperKit: 16kHz mono
    private let targetSampleRate: Double = 16000

    init() {
        preRollBuffer = CircularBuffer(capacity: preRollSampleCount, defaultValue: Float(0))
    }

    func requestPermission() async throws {
        let status = await AVCaptureDevice.requestAccess(for: .audio)
        if !status {
            throw AudioCaptureError.permissionDenied
        }
    }

    func start() async throws {
        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        if status == .denied || status == .restricted {
            throw AudioCaptureError.permissionDenied
        }

        if status == .notDetermined {
            try await requestPermission()
        }

        let engine = AVAudioEngine()
        let inputNode = engine.inputNode

        let inputFormat = inputNode.outputFormat(forBus: 0)
        guard inputFormat.sampleRate > 0 else {
            throw AudioCaptureError.noInputNode
        }

        // Create target format for WhisperKit
        guard let targetFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: targetSampleRate,
            channels: 1,
            interleaved: false
        ) else {
            throw AudioCaptureError.conversionFailed
        }

        // Create converter from input to target format
        guard let converter = AVAudioConverter(from: inputFormat, to: targetFormat) else {
            throw AudioCaptureError.conversionFailed
        }

        self.converter = converter

        // Install tap on input node
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: inputFormat) { [weak self] buffer, _ in
            Task {
                await self?.processAudioBuffer(buffer)
            }
        }

        do {
            try engine.start()
        } catch {
            throw AudioCaptureError.engineStartFailed
        }

        self.audioEngine = engine
        self.inputNode = inputNode
    }

    func stop() {
        inputNode?.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
        inputNode = nil
    }

    func startRecording() {
        // Prepend pre-roll buffer to recording
        recordingData = preRollBuffer?.toArray() ?? []
        isRecording = true
    }

    func clearPreRollBuffer() {
        preRollBuffer?.clear()
    }

    func stopRecording() async -> [Float] {
        isRecording = false

        // Wait for tail buffer (200ms)
        try? await Task.sleep(nanoseconds: UInt64(tailBufferDuration * 1_000_000_000))

        let result = recordingData
        recordingData = []

        return result
    }

    private func processAudioBuffer(_ buffer: AVAudioPCMBuffer) async {
        guard let converter = converter else { return }

        // Convert to 16kHz mono
        let convertedSamples = convertBuffer(buffer, using: converter)

        if isRecording {
            // Add to recording
            recordingData.append(contentsOf: convertedSamples)
        } else {
            // Add to pre-roll circular buffer
            preRollBuffer?.write(contentsOf: convertedSamples)
        }
    }

    private func convertBuffer(_ buffer: AVAudioPCMBuffer, using converter: AVAudioConverter) -> [Float] {
        let inputFormat = converter.inputFormat
        let outputFormat = converter.outputFormat

        // Calculate output frame count
        let ratio = outputFormat.sampleRate / inputFormat.sampleRate
        let outputFrameCount = AVAudioFrameCount(Double(buffer.frameLength) * ratio)

        guard let outputBuffer = AVAudioPCMBuffer(
            pcmFormat: outputFormat,
            frameCapacity: outputFrameCount
        ) else {
            return []
        }

        var error: NSError?
        var inputBufferConsumed = false

        converter.convert(to: outputBuffer, error: &error) { _, outStatus in
            if inputBufferConsumed {
                outStatus.pointee = .noDataNow
                return nil
            }
            inputBufferConsumed = true
            outStatus.pointee = .haveData
            return buffer
        }

        if error != nil {
            return []
        }

        // Extract float samples
        guard let channelData = outputBuffer.floatChannelData?[0] else {
            return []
        }

        return Array(UnsafeBufferPointer(start: channelData, count: Int(outputBuffer.frameLength)))
    }
}
