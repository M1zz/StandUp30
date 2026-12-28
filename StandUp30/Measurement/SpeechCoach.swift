import AVFoundation

/// Spoken feedback so the person never needs to look at the screen.
@MainActor
final class SpeechCoach {
    private let synthesizer = AVSpeechSynthesizer()
    private let voice = AVSpeechSynthesisVoice(language: AppLanguage.voiceCode)

    init() {
        // .playback keeps speech audible even when the ring/silent switch is on silent,
        // which is common on parents' phones.
        let audio = AVAudioSession.sharedInstance()
        try? audio.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? audio.setActive(true)
    }

    /// - Parameter interrupt: cut off anything currently being said (used for rep counts,
    ///   where a late number is worse than a skipped one).
    func say(_ text: String, interrupt: Bool = false) {
        if interrupt && synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = 0.47
        utterance.volume = 1.0
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
