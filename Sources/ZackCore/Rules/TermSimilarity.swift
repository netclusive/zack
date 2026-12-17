import Foundation

/// Stage 2 of term matching: how much a candidate sounds and reads like a term (spec 5.5).
enum TermSimilarity {
    /// A candidate matches from this score on.
    static let threshold = 0.74
    /// Both keys need at least this many characters.
    static let minimumLength = 5

    /// Damerau-Levenshtein distance, optimal string alignment variant.
    static func distance<T: Equatable>(_ a: [T], _ b: [T]) -> Int {
        guard !a.isEmpty else { return b.count }
        guard !b.isEmpty else { return a.count }
        var rows = [[Int]](repeating: [Int](repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in 0...a.count { rows[i][0] = i }
        for j in 0...b.count { rows[0][j] = j }
        for i in 1...a.count {
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                var best = min(rows[i - 1][j] + 1, rows[i][j - 1] + 1, rows[i - 1][j - 1] + cost)
                if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1] {
                    best = min(best, rows[i - 2][j - 2] + 1)
                }
                rows[i][j] = best
            }
        }
        return rows[a.count][b.count]
    }

    /// 1 minus the distance over the longer length.
    static func similarity<T: Equatable>(_ a: [T], _ b: [T]) -> Double {
        let longer = max(a.count, b.count)
        guard longer > 0 else { return 0 }
        return 1 - Double(distance(a, b)) / Double(longer)
    }

    /// Stage 2 needs a key of at least `minimumLength` characters without digits.
    static func applies(to key: String) -> Bool {
        key.count >= minimumLength && !key.contains(where: \.isASCIIDigit)
    }

    /// Score of a candidate key against a term key; 0 when stage 2 does not apply.
    static func score(candidate: String, term: String, words: Int) -> Double {
        score(
            candidate: candidate, code: SoundCode.code(candidate), term: term, termCode: SoundCode.code(term),
            words: words)
    }

    /// Same as `score(candidate:term:words:)` with the sound codes already computed.
    static func score(
        candidate: String, code candidateCode: [UInt8], term: String, termCode: [UInt8], words: Int
    ) -> Double {
        guard applies(to: candidate), applies(to: term) else { return 0 }
        if words > 1, candidate.first != term.first { return 0 }
        if candidate.hasPrefix(term), candidate.count > term.count { return 0 }
        if term.hasPrefix(candidate), term.count - candidate.count > 1 { return 0 }
        guard let first = candidateCode.first, first == termCode.first else { return 0 }
        let spelling = similarity(Array(candidate), Array(term))
        let sound = similarity(candidateCode, termCode)
        guard spelling > 0, sound > 0 else { return 0 }
        return (spelling * sound).squareRoot()
    }
}
