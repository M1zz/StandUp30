enum KoreanNumber {
    private static let ones = ["", "하나", "둘", "셋", "넷", "다섯", "여섯", "일곱", "여덟", "아홉"]
    private static let tens = ["", "열", "스물", "서른", "마흔", "쉰", "예순", "일흔", "여든", "아흔"]

    /// Native Korean counting word (하나, 둘, 셋 ...) for 1...99, which sounds natural for counting reps.
    static func native(_ n: Int) -> String {
        guard (1...99).contains(n) else { return "\(n)" }
        return tens[n / 10] + ones[n % 10]
    }
}
