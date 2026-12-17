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

    /// A term stage 2 may suggest, with its sound code.
    struct SoundAlike: Sendable {
        let term: Term
        let code: [UInt8]
    }

    private struct Candidate {
        let first: Int
        let count: Int
        let term: Term
        let score: Double
        /// Found by stage 1; otherwise a sound-alike from stage 2.
        let exact: Bool
    }

    private let byKey: [String: Term]
    /// Every spelling per key; text already in one of them stays as the vocabulary rule wrote it.
    private let spellingsByKey: [String: Set<String>]
    private let bySpokenKey: [String: [SpokenTerm]]
    /// In vocabulary order, so equal scores and lengths keep the earlier term.
    private let soundAlikes: [SoundAlike]
    private let knownWords: (any KnownWords)?

    public init(terms spellings: [String], knownWords: (any KnownWords)?) {
        var byKey: [String: Term] = [:]
        var spellingsByKey: [String: Set<String>] = [:]
        var bySpokenKey: [String: [SpokenTerm]] = [:]
        var soundAlikes: [SoundAlike] = []
        for spelling in spellings where Self.hasPlainEdges(spelling) {
            let key = TermKey.key(spelling)
            guard Self.keepsItsShape(spelling, key: key) else { continue }
            spellingsByKey[key, default: []].insert(spelling)
            guard byKey[key] == nil else { continue }
            let term = Term(spelling: spelling, key: key)
            byKey[key] = term
            if TermSimilarity.applies(to: key) {
                let code = SoundCode.code(key)
                if !code.isEmpty { soundAlikes.append(SoundAlike(term: term, code: code)) }
            }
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
        self.spellingsByKey = spellingsByKey
        self.bySpokenKey = bySpokenKey
        self.soundAlikes = soundAlikes
        self.knownWords = knownWords
    }

    public func apply(_ text: String, context: RuleContext) -> String {
        match(text, context: context).text
    }

    public func match(_ text: String, context: RuleContext) -> TermMatchOutcome {
        guard !byKey.isEmpty else { return TermMatchOutcome(text: text, exact: 0, similar: 0) }
        let words = Self.words(in: text)
        let english = context.language == .english
        let similar = knownWords != nil && context.language == .german
        let caseCommands =
            context.mode == .code ? CodeModeRule.caseCommandRanges(in: text, language: context.language) : []
        let leftToCodeMode = words.map { word in caseCommands.contains { $0.overlaps(word.core) } }
        let candidates = collectCandidates(
            words, skipping: leftToCodeMode, maxWords: english ? 1 : Self.maxWords, spoken: !english,
            similar: similar
        )
        .sorted { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            if lhs.count != rhs.count { return lhs.count > rhs.count }
            return lhs.first < rhs.first
        }
        var claimed = [Bool](repeating: false, count: words.count)
        var replacements: [(range: Range<String.Index>, spelling: String)] = []
        var exactCount = 0
        var similarCount = 0
        var known: [String: Bool] = [:]
        for candidate in candidates {
            let span = candidate.first..<candidate.first + candidate.count
            guard !span.contains(where: { claimed[$0] }) else { continue }
            for index in span { claimed[index] = true }
            let range = words[span.lowerBound].core.lowerBound..<words[span.upperBound - 1].core.upperBound
            guard spellingsByKey[candidate.term.key]?.contains(String(text[range])) != true else { continue }
            if !candidate.exact {
                guard !isGuarded(span.map { String(text[words[$0].core]) }, known: &known) else { continue }
            }
            replacements.append((range, candidate.term.spelling))
            if candidate.exact { exactCount += 1 } else { similarCount += 1 }
        }
        var result = ""
        var cursor = text.startIndex
        for replacement in replacements.sorted(by: { $0.range.lowerBound < $1.range.lowerBound }) {
            result += text[cursor..<replacement.range.lowerBound]
            result += replacement.spelling
            cursor = replacement.range.upperBound
        }
        result += text[cursor...]
        return TermMatchOutcome(text: result, exact: exactCount, similar: similarCount)
    }

    /// Candidates never include a word flagged in `skipping` (words after a case command in code mode).
    private func collectCandidates(
        _ words: [Word], skipping: [Bool], maxWords: Int, spoken: Bool, similar: Bool
    ) -> [Candidate] {
        var candidates: [Candidate] = []
        for first in words.indices {
            var key = ""
            var boundaries = [0]
            for last in first..<min(first + maxWords, words.count) {
                guard let wordKey = words[last].key, !skipping[last] else { break }
                if last > first, !words[last - 1].joinsNext { break }
                key += wordKey
                boundaries.append(key.count)
                let count = last - first + 1
                if let term = exactTerm(key: key, boundaries: boundaries, spoken: spoken) {
                    candidates.append(Candidate(first: first, count: count, term: term, score: 1, exact: true))
                } else if similar, let match = similarTerm(key: key, words: count) {
                    candidates.append(
                        Candidate(first: first, count: count, term: match.term, score: match.score, exact: false))
                }
            }
        }
        return candidates
    }

    /// Stage 2: the best-scoring term at or above the threshold; equal scores prefer the longer key.
    private func similarTerm(key: String, words: Int) -> (term: Term, score: Double)? {
        guard TermSimilarity.applies(to: key) else { return nil }
        let code = SoundCode.code(key)
        var best: (term: Term, score: Double)?
        for entry in soundAlikes {
            let score = TermSimilarity.score(
                candidate: key, code: code, term: entry.term.key, termCode: entry.code, words: words)
            guard score >= TermSimilarity.threshold else { continue }
            if let current = best,
                score < current.score || (score == current.score && entry.term.key.count <= current.term.key.count)
            {
                continue
            }
            best = (entry.term, score)
        }
        return best
    }

    /// Spell guard (spec 5.6): the dictionary form or every word being known blocks a sound-alike.
    private func isGuarded(_ spoken: [String], known: inout [String: Bool]) -> Bool {
        let form = spoken[0] + spoken.dropFirst().map { $0.lowercased() }.joined()
        if isKnown(form, known: &known) { return true }
        for word in spoken where !isKnown(word, known: &known) { return false }
        return true
    }

    /// Single characters count as known; without a spell checker everything does.
    private func isKnown(_ word: String, known: inout [String: Bool]) -> Bool {
        if word.count == 1 { return true }
        if let answer = known[word] { return answer }
        let answer = knownWords?.isKnown(word) ?? true
        known[word] = answer
        return answer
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

    /// Terms whose key alone is an everyday word or number stay out: keys without a letter ("1&1", "24/7") and
    /// short keys of spellings with other characters inside ("A/B", "E-ID").
    private static func keepsItsShape(_ spelling: String, key: String) -> Bool {
        guard key.contains(where: \.isLetter) else { return false }
        return key.count >= minSymbolKeyLength || spelling.allSatisfy(isWordCharacter)
    }

    /// Shortest key a term with spaces, hyphens or symbols inside needs ("Wi-Fi").
    private static let minSymbolKeyLength = 4

    private static func isWordCharacter(_ character: Character) -> Bool {
        character.isLetter || character.isNumber
    }
}
