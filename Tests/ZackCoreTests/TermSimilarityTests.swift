import Testing

@testable import ZackCore

@Test(arguments: [
    ("Merge-Request", "mergerequest"), ("Grünwerk", "gruenwerk"), ("Crème", "creme"),
    ("Fußweg", "fussweg"), (".NET", "net"), ("M1", "m1"),
])
func termKeyNormalizes(text: String, key: String) { #expect(TermKey.key(text) == key) }

@Test func spokenFormsSpellEveryDigitInGermanAndEnglish() {
    let forms = TermKey.spokenForms(of: "modellx9")
    #expect(
        forms == [
            [.init(text: "modellx", isNumberWord: false), .init(text: "neun", isNumberWord: true)],
            [.init(text: "modellx", isNumberWord: false), .init(text: "nine", isNumberWord: true)],
        ])
    #expect(TermKey.spokenForms(of: "homebrew").isEmpty)
    #expect(TermKey.spokenForms(of: "c5").first?.last?.text == "fuenf")
}

@Test(
    arguments: [
        ("Wikipedia", [3, 4, 1, 2]), ("Müller-Lüdenscheidt", [6, 5, 7, 5, 2, 6, 8, 2]),
        ("Homebrew", [0, 6, 1, 7]), ("Fawst", [3, 8, 2]), ("Fast", [3, 8, 2]), ("Wanne", [3, 6]), ("Löwe", [5, 3]),
    ] as [(String, [UInt8])])
func soundCodeFollowsColognePhonetics(text: String, code: [UInt8]) {
    #expect(SoundCode.code(TermKey.key(text)) == code)
}

@Test func distanceIsOptimalStringAlignment() {
    #expect(TermSimilarity.distance(Array("ab"), Array("ba")) == 1)
    #expect(TermSimilarity.distance(Array("ca"), Array("abc")) == 3)
}

@Test(
    arguments: [
        ("Homeprew", "Homebrew", 1, 0.935), ("Fluxoma", "Fluxomat", 1, 0.854), ("Fluksomat", "Fluxomat", 1, 0.882),
        ("Fluksomat", "Fluxometer", 1, 0.655), ("Home Prew", "Homebrew", 2, 0.935), ("X Kode", "Xcode", 2, 0.894),
        ("Dockers", "Docker", 1, 0.0), ("Fluxom", "Fluxomat", 1, 0.0), ("Flux", "Fluxomat", 1, 0.0),
        ("Blumomat", "Fluxomat", 1, 0.0), ("Modell X8", "Modell X9", 2, 0.0),
    ] as [(String, String, Int, Double)])
func scoreMatchesTheSpec(candidate: String, term: String, words: Int, score: Double) {
    let actual = TermSimilarity.score(candidate: TermKey.key(candidate), term: TermKey.key(term), words: words)
    #expect(abs(actual - score) < 0.0005)
}
