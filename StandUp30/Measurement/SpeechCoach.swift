import AVFoundation

/// Spoken feedback so the person never needs to look at the screen.
final class SpeechCoach {
    private let synthesizer = AVSpeechSynthesizer()
    private let voice = AVSpeechSynthesisVoice(language: "ko-KR")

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

enum KoreanNumber {
    private static let ones = ["", "하나", "둘", "셋", "넷", "다섯", "여섯", "일곱", "여덟", "아홉"]
    private static let tens = ["", "열", "스물", "서른", "마흔", "쉰", "예순", "일흔", "여든", "아흔"]

    /// Native Korean counting word (하나, 둘, 셋 ...) for 1...99, which sounds natural for counting reps.
    static func native(_ n: Int) -> String {
        guard (1...99).contains(n) else { return "\(n)" }
        return tens[n / 10] + ones[n % 10]
    }
}
