import Foundation

/// The language the app is showing right now. Korean is the original; every other language follows English.
enum AppLanguage {
    static var isKorean: Bool {
        Bundle.main.preferredLocalizations.first?.hasPrefix("ko") ?? true
    }

    /// Dates in shared text follow the language of the words around them.
    static var locale: Locale { isKorean ? Locale(identifier: "ko_KR") : .current }

    /// Voice for spoken guidance.
    static var voiceCode: String { isKorean ? "ko-KR" : "en-US" }

    /// What to say for a rep count: 하나, 둘, 셋 in Korean, the plain number elsewhere.
    static func spokenNumber(_ n: Int) -> String {
        isKorean ? KoreanNumber.native(n) : "\(n)"
    }

    /// Help and privacy pages live at the site root in Korean and under `en/` in English.
    static func page(_ name: String) -> URL {
        URL(string: "https://m1zz.github.io/StandUp30/\(isKorean ? "" : "en/")\(name)")!
    }
}
