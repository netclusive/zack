import Foundation

/// Spelling-independent key of a word or term: lowercase a–z and 0–9 only.
enum TermKey {
    /// One part of a spoken form: letters as written, or one digit as a number word.
    struct Piece: Equatable, Sendable {
        let text: String
        let isNumberWord: Bool
    }

    /// "Merge-Request" → "mergerequest", "Grünwerk" → "gruenwerk", "Crème" → "creme".
    static func key(_ text: some StringProtocol) -> String {
        var key = ""
        for character in text {
            let lower = character.lowercased()
            let expanded: String =
                switch lower {
                case "ä": "ae"
                case "ö": "oe"
                case "ü": "ue"
                case "ß": "ss"
                default: lower.folding(options: .diacriticInsensitive, locale: nil)
                }
            for scalar in expanded.unicodeScalars where isKeyScalar(scalar) {
                key.unicodeScalars.append(scalar)
            }
        }
        return key
    }

    /// The key with every digit spelled as a number word, once in German and once in English;
    /// empty when the key has no digit.
    static func spokenForms(of key: String) -> [[Piece]] {
        guard key.contains(where: \.isASCIIDigit) else { return [] }
        return [germanDigits, englishDigits].map { words in
            var pieces: [Piece] = []
            var letters = ""
            for character in key {
                if let digit = character.wholeNumberValue, character.isASCIIDigit {
                    if !letters.isEmpty { pieces.append(Piece(text: letters, isNumberWord: false)) }
                    letters = ""
                    pieces.append(Piece(text: words[digit], isNumberWord: true))
                } else {
                    letters.append(character)
                }
            }
            if !letters.isEmpty { pieces.append(Piece(text: letters, isNumberWord: false)) }
            return pieces
        }
    }

    private static let germanDigits = [
        "null", "eins", "zwei", "drei", "vier", "fuenf", "sechs", "sieben", "acht", "neun",
    ]
    private static let englishDigits = [
        "zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine",
    ]

    private static func isKeyScalar(_ scalar: Unicode.Scalar) -> Bool {
        ("a"..."z").contains(scalar) || ("0"..."9").contains(scalar)
    }
}

extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}
