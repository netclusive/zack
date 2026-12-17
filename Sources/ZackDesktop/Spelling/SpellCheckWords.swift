import AppKit
import Synchronization
import ZackCore

/// Words the macOS spell checker knows in German or English; guards sound-alike term matching.
public final class SpellCheckWords: KnownWords {
    /// Spell checker language identifiers, German first.
    private let languages: [String]
    /// NSSpellChecker promises no thread safety; Zack's own calls run one at a time.
    private let lock = Mutex(())

    private init(languages: [String]) {
        self.languages = languages
    }

    /// Nil unless the spell checker offers German and English; the first check loads the dictionaries.
    public static func make() -> SpellCheckWords? {
        let available = NSSpellChecker.shared.availableLanguages
        func identifier(for code: String) -> String? {
            available.first { $0.split(separator: "_").first.map(String.init) == code }
        }
        guard let german = identifier(for: "de"), let english = identifier(for: "en") else { return nil }
        let words = SpellCheckWords(languages: [german, english])
        _ = words.isKnown("Haus")
        return words
    }

    /// True when German or English spelling accepts the word.
    public func isKnown(_ word: String) -> Bool {
        lock.withLock { _ in
            let checker = NSSpellChecker.shared
            return languages.contains { language in
                checker.checkSpelling(
                    of: word, startingAt: 0, language: language, wrap: false, inSpellDocumentWithTag: 0,
                    wordCount: nil
                ).location == NSNotFound
            }
        }
    }
}

/// Thread-safe holder the processor factory reads per dictation; empty until the spell checker is warm.
public final class KnownWordsSlot: Sendable {
    private let value = Mutex<(any KnownWords)?>(nil)

    public init() {}

    public var current: (any KnownWords)? { value.withLock { $0 } }

    public func set(_ words: (any KnownWords)?) {
        value.withLock { $0 = words }
    }
}
