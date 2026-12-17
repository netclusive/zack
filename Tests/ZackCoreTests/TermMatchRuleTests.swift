import Testing
import ZackTestSupport

@testable import ZackCore

private func match(
    _ text: String, _ terms: [String], known: Set<String>? = nil, mode: TextMode = .prose,
    language: DictationLanguage = .german
) -> TermMatchOutcome {
    TermMatchRule(terms: terms, knownWords: known.map { FakeKnownWords($0) })
        .match(text, context: RuleContext(mode: mode, language: language))
}

@Test(
    arguments: [
        ("Wir nutzen PHP Stan.", ["PHPStan"], "Wir nutzen PHPStan."),
        ("Öffne X-Code bitte.", ["Xcode"], "Öffne Xcode bitte."),
        ("Der merge-request ist offen.", ["Merge Request"], "Der Merge Request ist offen."),
        ("Das Gruenwerk lädt.", ["Grünwerk"], "Das Grünwerk lädt."),
        ("Home Brew Prew", ["Homebrew"], "Homebrew Prew"),
        ("Docker File", ["Docker", "Dockerfile"], "Dockerfile"),
        ("Docker Files", ["Docker", "Dockerfile"], "Docker Files"),
        ("PHP, Stan", ["PHPStan"], "PHP, Stan"),
        ("PHP\nStan", ["PHPStan"], "PHP\nStan"),
        ("A B C D", ["ABCD"], "A B C D"),
        ("Schreib an merge.request@example.com", ["Merge Request"], "Schreib an merge.request@example.com"),
        ("Das ist meins.", ["M1"], "Das ist meins."),
        ("Das ist M eins.", ["M1"], "Das ist M1."),
        ("Das Modell X neun", ["Modell X9"], "Das Modell X9"),
        ("Das Modell X nine", ["Modell X9"], "Das Modell X9"),
        ("Ich schreibe C++.", ["C++"], "Ich schreibe C++."),
        ("Vitamin C hilft.", ["C#"], "Vitamin C hilft."),
        ("Das läuft auf net.", [".NET"], "Das läuft auf net."),
        ("Das Set up ist fertig.", ["Setup"], "Das Setup ist fertig."),
        ("PHP Stan", [], "PHP Stan"),
        // Review Focus 1, 2, 3, 5
        ("„PHP Stan“ und (X-Code)", ["PHPStan", "Xcode"], "„PHPStan“ und (Xcode)"),
        ("PHP  Stan und PHP\tStan", ["PHPStan"], "PHPStan und PHPStan"),
        ("Das Homebrew-Paket und Homebrew's Formel", ["Homebrew"], "Das Homebrew-Paket und Homebrew's Formel"),
        ("Nutzt du PHP Stan?", ["PHPStan"], "Nutzt du PHPStan?"),
        ("Nutzt du PHP Stan…", ["PHPStan"], "Nutzt du PHPStan…"),
    ] as [(String, [String], String)])
func stageOneJoinsLetterEqualTerms(text: String, terms: [String], expected: String) {
    #expect(match(text, terms).text == expected)
}

@Test func englishStageOneMatchesSingleWordsOnly() {
    #expect(match("Please set up the account.", ["Setup"], language: .english).text == "Please set up the account.")
    #expect(match("The set-up is done.", ["Setup"], language: .english).text == "The Setup is done.")
}

@Test func firstTermWithTheSameKeyWins() {  // Review Focus 4
    #expect(match("Push nach git hub.", ["GitHub", "Github"]).text == "Push nach GitHub.")
}

/// Without their symbols these terms are everyday words or numbers; the vocabulary rule keeps handling them.
@Test(
    arguments: [
        ("Wir haben 11 Server.", ["1&1"]),
        ("Wir sind 247 erreichbar.", ["24/7"]),
        ("Das gilt ab morgen.", ["A/B"]),
        ("Das dauert ca. 5 Minuten.", ["C&A"]),
        ("Er leistet den Eid.", ["E-ID"]),
    ] as [(String, [String])])
func termsWithoutTheirSymbolsStayOut(text: String, terms: [String]) {
    #expect(match(text, terms, known: []).text == text)
}

@Test func longerTermsWithSymbolsInsideStillJoin() {
    #expect(match("Wir nutzen TCP IP und Wi Fi.", ["TCP/IP", "Wi-Fi"]).text == "Wir nutzen TCP/IP und Wi-Fi.")
}

@Test func countsOnlyChangedReplacements() {
    #expect(
        match("Öffne X-Code und PHP Stan.", ["Xcode", "PHPStan"])
            == TermMatchOutcome(text: "Öffne Xcode und PHPStan.", exact: 2, similar: 0))
    #expect(match("Öffne Xcode.", ["Xcode"]).exact == 0)
}

@Test(
    arguments: [
        ("Ich nutze Homeprew.", ["Homebrew"], Set<String>(), "Ich nutze Homebrew."),
        ("Ich nutze Homeprew.", ["Homebrew"], ["homeprew"], "Ich nutze Homeprew."),
        ("Home Prew", ["Homebrew"], ["home"], "Homebrew"),
        ("Home Prew", ["Homebrew"], ["home", "prew"], "Home Prew"),
        ("Home Prew", ["Homebrew"], ["homeprew"], "Home Prew"),
        ("X Kode", ["Xcode"], Set<String>(), "Xcode"),
        ("X Kode", ["Xcode"], ["kode"], "X Kode"),
        ("Dockers und Fluxom", ["Docker", "Fluxomat"], Set<String>(), "Dockers und Fluxom"),
        ("Der Fluxoma läuft.", ["Fluxomat"], Set<String>(), "Der Fluxomat läuft."),
        ("Fluksomat", ["Fluxometer", "Fluxomat"], Set<String>(), "Fluxomat"),
        ("Fluxomat iks", ["Fluxomat", "Fluxomatix"], Set<String>(), "Fluxomat iks"),  // unchanged match claims its word
        ("Modell X8", ["Modell X9"], Set<String>(), "Modell X8"),
        ("Das Homeprew-Paket", ["Homebrew"], Set<String>(), "Das Homeprew-Paket"),  // Review Focus 3
    ] as [(String, [String], Set<String>, String)])
func stageTwoReplacesUnknownSoundAlikes(text: String, terms: [String], known: Set<String>, expected: String) {
    #expect(match(text, terms, known: known).text == expected)
}

@Test func stageTwoNeedsGermanAndKnownWords() {
    #expect(match("I use Homeprew.", ["Homebrew"], known: [], language: .english).text == "I use Homeprew.")
    #expect(match("Ich nutze Homeprew.", ["Homebrew"]).text == "Ich nutze Homeprew.")
}

@Test func caseCommandWordsStayForCodeMode() {
    #expect(match("snake case php stan", ["PHPStan"], known: [], mode: .code).text == "snake case php stan")
    #expect(match("snake case php stan", ["PHPStan"], known: []).text == "snake case PHPStan")
}

@Test func hyphenatedIdentifierTakesTheTermSpellingInCodeMode() {  // Spec 12: documented behaviour
    #expect(match("git checkout merge-request", ["Merge Request"], mode: .code).text == "git checkout Merge Request")
}

@Test func stageTwoRunsInCodeModeAndIsCounted() {
    #expect(
        match("Öffne X-Code und Homeprew", ["Xcode", "Homebrew"], known: [], mode: .code)
            == TermMatchOutcome(text: "Öffne Xcode und Homebrew", exact: 1, similar: 1))
}
