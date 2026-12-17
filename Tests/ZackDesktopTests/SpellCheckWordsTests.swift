import AppKit
import Testing
import ZackCore
import ZackTestSupport

@testable import ZackDesktop

@Test func spellCheckWordsKnowsGermanAndEnglish() throws {
    let words = try #require(SpellCheckWords.make())
    #expect(words.isKnown("Haus"))
    #expect(words.isKnown("house"))
    #expect(!words.isKnown("Xqzvrtpl"))
}

/// Spec 12: NSSpellChecker promises no thread safety. Zack's calls run in the background while AppKit's
/// own text fields check spelling on the main thread.
@MainActor @Test func spellCheckWordsWorksBesideMainThreadChecks() async throws {
    let words = try #require(SpellCheckWords.make())
    let background = Task.detached {
        (0..<2_000).allSatisfy { _ in words.isKnown("Haus") && !words.isKnown("Xqzvrtpl") }
    }
    for _ in 0..<2_000 {
        let range = NSSpellChecker.shared.checkSpelling(of: "Haus Xqzvrtpl", startingAt: 0)
        #expect(range.location == 5)
    }
    #expect(await background.value)
}

@Test func slotHoldsTheLatestWords() {
    let slot = KnownWordsSlot()
    #expect(slot.current == nil)
    slot.set(FakeKnownWords(["a"]))
    #expect(slot.current?.isKnown("a") == true)
}
