import Foundation
import Testing
import ZackTestSupport

@testable import ZackCore

private let second = AudioClip(samples: Array(repeating: 0, count: 16_000))

/// Words of `text` split at spaces, confidence 0.99 unless `low` names the word.
private func recognition(_ text: String, low: [String: Float] = [:]) -> Recognition {
    let words = text.split(separator: " ").map { word in
        let bare = word.trimmingCharacters(in: .punctuationCharacters)
        return RecognizedWord(text: String(word), confidence: low[bare] ?? 0.99)
    }
    return Recognition(text: text, words: words)
}

@Test func matchedWordsAreNotSentToTheTermCheck() async {
    let opinion = RecordingSecondOpinion(.answer("Über Homebrew ziehe ich gitleaks."))
    let processor = TextProcessor(vocabulary: VocabularyFile.parse("Homebrew\ngitleaks"), secondOpinion: opinion)
    let result = await processor.process(
        recognition("Über Home Brew ziehe ich gitleaks.", low: ["Home": 0.3, "Brew": 0.3]), audio: second,
        context: RuleContext())
    #expect(result.final == "Über Homebrew ziehe ich gitleaks.")
    #expect(!result.checked)
    #expect(result.matchedExact == 1)
}

@Test func secondOpinionTextIsMatchedToo() async {
    let opinion = RecordingSecondOpinion(.answer("Über Home-Brew ziehe ich gitleaks."))
    let processor = TextProcessor(vocabulary: VocabularyFile.parse("Homebrew\ngitleaks"), secondOpinion: opinion)
    let result = await processor.process(
        recognition("Über Homeroot ziehe ich gitleaks.", low: ["Homeroot": 0.35]), audio: second,
        context: RuleContext())
    #expect(result.body == "Über Homebrew ziehe ich gitleaks.")
}

@Test func knownWordsEnableStageTwoAndCount() async {
    let processor = TextProcessor(vocabulary: VocabularyFile.parse("Homebrew"), knownWords: FakeKnownWords([]))
    let result = await processor.process("Ich nutze Homeprew.", context: RuleContext())
    #expect(result.final == "Ich nutze Homebrew.")
    #expect(result.matchedSimilar == 1)
}

@Test func snippetsCountNothing() async {
    let processor = TextProcessor(
        vocabulary: VocabularyFile.parse("Homebrew"), snippets: [Snippet(name: "Gruß", text: "Viele Grüße")])
    let result = await processor.process("Baustein Gruß.", context: RuleContext())
    #expect(result.final == "Viele Grüße")
    #expect(result.matchedExact == 0 && result.matchedSimilar == 0)
}

@Test func caseCommandsKeepTermWordsInCodeMode() {  // exemption from Task 4, now in the chain
    let processor = TextProcessor(
        vocabulary: VocabularyFile.parse("PHPStan\nXcode\nMerge Request"), knownWords: FakeKnownWords([]))
    let code = RuleContext(mode: .code)
    #expect(processor.applyingRules("snake case php stan", context: code) == "php_stan")
    #expect(processor.applyingRules("camel case x code", context: code) == "xCode")
    #expect(processor.applyingRules("snake case merge request", context: code) == "merge_request")
    #expect(processor.applyingRules("öffne x code", context: code) == "öffne Xcode")
}

@Test func fillersInsideACaseCommandKeepTheIdentifier() {
    let processor = TextProcessor(vocabulary: VocabularyFile.parse("PHPStan"), knownWords: FakeKnownWords([]))
    let code = RuleContext(mode: .code)
    #expect(processor.applyingRules("snake äh case php stan", context: code) == "php_stan")
    #expect(processor.applyingRules("snake, ähm, case php stan", context: code) == "php_stan")
    #expect(processor.applyingRules("snake case php äh stan", context: code) == "php_stan")
}

@Test func spellingsOfOneKeyKeepTheVocabularyRuleResult() async {
    let both = TextProcessor(vocabulary: VocabularyFile.parse("GitHub\nGithub"))
    let result = await both.process("Ich pushe auf GitHub.", context: RuleContext())
    #expect(result.final == "Ich pushe auf Github.")
    #expect(result.matchedExact == 0)
    let replaced = TextProcessor(vocabulary: VocabularyFile.parse("Github\ngit hub => GitHub"))
    #expect(replaced.applyingRules("Ich pushe auf git hub.", context: RuleContext()) == "Ich pushe auf GitHub.")
}

@Test func aFillerNextToAShortSymbolTermStaysAFiller() {
    let text = "Hm, das passt."
    let plain = TextProcessor(vocabulary: Vocabulary()).applyingRules(text, context: RuleContext())
    #expect(
        TextProcessor(vocabulary: VocabularyFile.parse("H&M")).applyingRules(text, context: RuleContext()) == plain)
}
