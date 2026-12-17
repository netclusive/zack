import Testing
import ZackCore
import ZackTestSupport

@testable import BenchSupport

@Test func textMatchListsOnlyLinesTheMatcherChanged() {
    let report = TextMatch.run(
        lines: ["Wir nutzen PHP Stan.", "Ich nutze Homeprew.", "", "Das ist äh gut."],
        vocabulary: VocabularyFile.parse("PHPStan\nHomebrew"), knownWords: FakeKnownWords([]),
        context: RuleContext())
    #expect(
        report == """
            - Wir nutzen PHP Stan.
            + Wir nutzen PHPStan.
            - Ich nutze Homeprew.
            + Ich nutze Homebrew.
            changed 2 of 3 lines (exact 1, similar 1)
            """)
}
