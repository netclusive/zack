import ZackCore

/// Known words for tests: compares lowercased, so "Home" is known when "home" is listed.
public struct FakeKnownWords: KnownWords {
    private let words: Set<String>

    public init(_ words: Set<String>) {
        self.words = Set(words.map { $0.lowercased() })
    }

    public func isKnown(_ word: String) -> Bool { words.contains(word.lowercased()) }
}
