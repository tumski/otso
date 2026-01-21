import AppKit

final class SoundService {
    /// Sound played when recording starts
    private let startSound: NSSound?

    /// Sound played when transcription completes
    private let completeSound: NSSound?

    init() {
        // Use system sounds
        startSound = NSSound(named: "Tink")
        completeSound = NSSound(named: "Glass")
    }

    /// Play sound indicating recording has started
    func playStartSound() {
        startSound?.play()
    }

    /// Play sound indicating transcription is complete
    func playCompleteSound() {
        completeSound?.play()
    }
}
