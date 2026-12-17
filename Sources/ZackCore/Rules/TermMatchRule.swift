import Foundation

/// Text after term matching and how many terms each stage set.
public struct TermMatchOutcome: Sendable, Equatable {
    public let text: String
    /// Replacements whose letters equal the term's (stage 1).
    public let exact: Int
    /// Replacements of sound-alike words (stage 2).
    public let similar: Int
}

/// Writes vocabulary terms in their spelling when the recognizer wrote them apart, hyphenated or in other case.
public struct TermMatchRule: TextRule {
    /// A candidate spans at most this many words.
    public static let maxWords = 3

    struct Term: Sendable {
        let spelling: String
        let key: String
    }

    /// A term with digits spelled as number words; `numberWords` are offsets in the joined key.
    struct SpokenTerm: Sendable {
        let term: Term
        let numberWords: [Range<Int>]
    }

    /// One whitespace-separated word; `core` runs from its first to its last letter or digit.
    struct Word {
        let core: Range<String.Index>
        let key: String?
        /// A candidate may go on to the next word: no punctuation or line break in between.
        var joinsNext = false
    }

    private struct Candidate {
        let first: Int
        let count: Int
        let term: Term
        let score: Double
    }

    private let byKey: [String: Term]
    private let bySpokenKey: [String: [SpokenTerm]]
    private let knownWords: (any KnownWords)?

    public init(terms spellings: [String], knownWords: (any KnownWords)?) {
        var byKey: [String: Term] = [:]
        var bySpokenKey: [String: [SpokenTerm]] = [:]
        for spelling in spellings where Self.hasPlainEdges(spelling) {
            let key = TermKey.key(spelling)
            guard !key.isEmpty, byKey[key] == nil else { continue }
            let term = Term(spelling: spelling, key: key)
            byKey[key] = term
            for form in TermKey.spokenForms(of: key) {
                var offset = 0
                var numberWords: [Range<Int>] = []
                for piece in form {
                    if piece.isNumberWord { numberWords.append(offset..<offset + piece.text.count) }
                    offset += piece.text.count
                }
                bySpokenKey[form.map(\.text).joined(), default: []]
                    .append(SpokenTerm(term: term, numberWords: numberWords))
            }
        }
        self.byKey = byKey
        self.bySpokenKey = bySpokenKey
        self.knownWords = knownWords
    }

    public func apply(_ text: String, context: RuleContext) -> String {
        match(text, context: context).text
    }

    public func match(_ text: String, context: RuleContext) -> TermMatchOutcome {
        guard !byKey.isEmpty else { return TermMatchOutcome(text: text, exact: 0, similar: 0) }
        let words = Self.words(in: text)
        let english = context.language == .english
        let candidates = collectCandidates(words, maxWords: english ? 1 : Self.maxWords, spoken: !english)
            .sorted { lhs, rhs in
                if lhs.score != rhs.score { return lhs.score > rhs.score }
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                return lhs.first < rhs.first
            }
        var claimed = [Bool](repeating: false, count: words.count)
        var replacements: [(range: Range<String.Index>, spelling: String)] = []
        var exact = 0
        for candidate in candidates {
            let span = candidate.first..<candidate.first + candidate.count
            guard !span.contains(where: { claimed[$0] }) else { continue }
            for index in span { claimed[index] = true }
            let range = words[span.lowerBound].core.lowerBound..<words[span.upperBound - 1].core.upperBound
            guard text[range] != candidate.term.spelling else { continue }
            replacements.append((range, candidate.term.spelling))
            exact += 1
        }
        var result = ""
        var cursor = text.startIndex
        for replacement in replacements.sorted(by: { $0.range.lowerBound < $1.range.lowerBound }) {
            result += text[cursor..<replacement.range.lowerBound]
            result += replacement.spelling
            cursor = replacement.range.upperBound
        }
        result += text[cursor...]
        return TermMatchOutcome(text: result, exact: exact, similar: 0)
    }

    private func collectCandidates(_ words: [Word], maxWords: Int, spoken: Bool) -> [Candidate] {
        var candidates: [Candidate] = []
        for first in words.indices {
            var key = ""
            var boundaries = [0]
            for last in first..<min(first + maxWords, words.count) {
                guard let wordKey = words[last].key else { break }
                if last > first, !words[last - 1].joinsNext { break }
                key += wordKey
                boundaries.append(key.count)
                if let term = exactTerm(key: key, boundaries: boundaries, spoken: spoken) {
                    candidates.append(Candidate(first: first, count: last - first + 1, term: term, score: 1))
                }
            }
        }
        return candidates
    }

    /// Stage 1: the key equals a term's, or a spoken form of it whose number words are whole words.
    private func exactTerm(key: String, boundaries: [Int], spoken: Bool) -> Term? {
        if let term = byKey[key] { return term }
        guard spoken, let entries = bySpokenKey[key] else { return nil }
        let cuts = Set(boundaries)
        return entries.first { entry in
            entry.numberWords.allSatisfy { cuts.contains($0.lowerBound) && cuts.contains($0.upperBound) }
        }?.term
    }

    static func words(in text: String) -> [Word] {
        var tokens: [Range<String.Index>] = []
        var index = text.startIndex
        while index < text.endIndex {
            guard !text[index].isWhitespace else {
                index = text.index(after: index)
                continue
            }
            let start = index
            while index < text.endIndex, !text[index].isWhitespace { index = text.index(after: index) }
            tokens.append(start..<index)
        }
        var words = tokens.map { token -> Word in
            let token = text[token]
            guard let start = token.firstIndex(where: isWordCharacter),
                let end = token.lastIndex(where: isWordCharacter)
            else { return Word(core: token.startIndex..<token.endIndex, key: nil) }
            let core = start..<token.index(after: end)
            let key = TermKey.key(text[core])
            return Word(core: core, key: token.contains("@") || key.isEmpty ? nil : key)
        }
        for index in words.indices.dropLast() {
            let token = tokens[index]
            let next = tokens[index + 1]
            words[index].joinsNext =
                words[index].key != nil && words[index + 1].key != nil
                && words[index].core.upperBound == token.upperBound
                && words[index + 1].core.lowerBound == next.lowerBound
                && !text[token.upperBound..<next.lowerBound].contains(where: \.isNewline)
        }
        return words
    }

    /// Spellings that start or end with something else than a letter or digit ("C++", ".NET") stay out.
    private static func hasPlainEdges(_ spelling: String) -> Bool {
        guard let first = spelling.first, let last = spelling.last else { return false }
        return isWordCharacter(first) && isWordCharacter(last)
    }

    private static func isWordCharacter(_ character: Character) -> Bool {
        character.isLetter || character.isNumber
    }
}
