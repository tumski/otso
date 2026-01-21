import Foundation
import Combine

@MainActor
final class AppViewModel: ObservableObject {
    @Published private(set) var state: AppState = .idle
    @Published private(set) var selectedModel: WhisperModel = .defaultModel
    @Published private(set) var selectedLanguage: Language = .defaultLanguage
    @Published private(set) var isModelLoaded = false
    @Published private(set) var lastTranscription: String?
    @Published private(set) var lastError: String?

    private let audioService: AudioCaptureService
    private let whisperService: WhisperKitService
    private let hotkeyService: HotkeyService
    private let clipboardService: ClipboardService
    private let soundService: SoundService

    init() {
        self.audioService = AudioCaptureService()
        self.whisperService = WhisperKitService()
        self.hotkeyService = HotkeyService()
        self.clipboardService = ClipboardService()
        self.soundService = SoundService()
    }

    // Pre-roll buffer fill time in seconds
    private let preRollFillDuration: TimeInterval = 0.4

    func initialize() async {
        // Setup hotkey callback
        hotkeyService.onHotkeyPressed = { [weak self] in
            Task { @MainActor in
                await self?.toggleRecording()
            }
        }

        // Register hotkey
        hotkeyService.register()

        // Load default model
        await loadModel(selectedModel)
    }

    func toggleRecording() async {
        switch state {
        case .idle:
            await startRecording()
        case .recording:
            await stopRecording()
        case .processing:
            break
        }
    }

    private func startRecording() async {
        guard isModelLoaded else {
            lastError = "Model not loaded"
            return
        }

        // Start audio engine on-demand
        do {
            await audioService.clearPreRollBuffer()
            try await audioService.start()
        } catch {
            lastError = "Failed to start audio: \(error.localizedDescription)"
            return
        }

        // Wait for pre-roll buffer to fill
        try? await Task.sleep(nanoseconds: UInt64(preRollFillDuration * 1_000_000_000))

        soundService.playStartSound()
        await audioService.startRecording()
        state = .recording
    }

    private func stopRecording() async {
        state = .processing

        // Get audio data with tail buffer
        let audioData = await audioService.stopRecording()

        // Stop the audio engine to remove recording indicator
        await audioService.stop()

        guard !audioData.isEmpty else {
            state = .idle
            lastError = "No audio recorded"
            return
        }

        // Transcribe
        do {
            let transcription = try await whisperService.transcribe(audioData: audioData, language: selectedLanguage.code)
            lastTranscription = transcription

            if !transcription.isEmpty {
                // Copy to clipboard and paste (like Espanso/TextExpander behavior)
                clipboardService.copy(transcription)
                clipboardService.paste()
            }

            soundService.playCompleteSound()
        } catch {
            lastError = "Transcription failed: \(error.localizedDescription)"
        }

        state = .idle
    }

    func selectModel(_ model: WhisperModel) async {
        guard model != selectedModel else { return }
        selectedModel = model
        isModelLoaded = false
        await loadModel(model)
    }

    func selectLanguage(_ language: Language) {
        guard language != selectedLanguage else { return }
        selectedLanguage = language
    }

    private func loadModel(_ model: WhisperModel) async {
        do {
            try await whisperService.loadModel(model)
            isModelLoaded = true
        } catch {
            lastError = "Failed to load model: \(error.localizedDescription)"
            isModelLoaded = false
        }
    }

    func requestMicrophoneAccess() async {
        do {
            try await audioService.requestPermission()
        } catch {
            lastError = "Microphone access denied"
        }
    }
}
