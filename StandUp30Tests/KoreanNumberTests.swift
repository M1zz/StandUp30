import Testing
@testable import StandUp30

struct KoreanNumberTests {
    @Test(arguments: [
        (1, "하나"), (2, "둘"), (3, "셋"), (9, "아홉"), (10, "열"), (11, "열하나"),
        (15, "열다섯"), (20, "스물"), (21, "스물하나"), (30, "서른"), (48, "마흔여덟"), (99, "아흔아홉"),
    ])
    func nativeCountingWords(number: Int, word: String) {
        #expect(KoreanNumber.native(number) == word)
    }

    @Test func outOfRangeFallsBackToDigits() {
        #expect(KoreanNumber.native(0) == "0")
        #expect(KoreanNumber.native(100) == "100")
        #expect(KoreanNumber.native(-3) == "-3")
    }
}
