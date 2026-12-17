/// Cologne phonetics on a term key, with one change: a "w" after a vowel and not before one is silent.
enum SoundCode {
    static func code(_ key: String) -> [UInt8] {
        let letters = droppingSilentW(Array(key))
        var raw: [UInt8] = []
        for index in letters.indices {
            let previous: Character? = index > 0 ? letters[index - 1] : nil
            let next: Character? = index + 1 < letters.count ? letters[index + 1] : nil
            raw += digits(for: letters[index], previous: previous, next: next, isFirst: index == 0)
        }
        var collapsed: [UInt8] = []
        for digit in raw where digit != collapsed.last { collapsed.append(digit) }
        return collapsed.enumerated().filter { $0.offset == 0 || $0.element != 0 }.map(\.element)
    }

    private static let vowels: Set<Character> = ["a", "e", "i", "o", "u", "y"]

    private static func droppingSilentW(_ letters: [Character]) -> [Character] {
        letters.indices.compactMap { index in
            let letter = letters[index]
            guard letter == "w", index > 0, vowels.contains(letters[index - 1]) else { return letter }
            let next: Character? = index + 1 < letters.count ? letters[index + 1] : nil
            return next.map(vowels.contains) == true ? letter : nil
        }
    }

    private static func digits(for letter: Character, previous: Character?, next: Character?, isFirst: Bool)
        -> [UInt8]
    {
        switch letter {
        case "a", "e", "i", "j", "o", "u", "y": return [0]
        case "h": return []
        case "b": return [1]
        case "p": return next == "h" ? [3] : [1]
        case "d", "t": return next.map { "csz".contains($0) } == true ? [8] : [2]
        case "f", "v", "w": return [3]
        case "g", "k", "q": return [4]
        case "c": return cDigit(previous: previous, next: next, isFirst: isFirst)
        case "x": return previous.map { "ckq".contains($0) } == true ? [8] : [4, 8]
        case "l": return [5]
        case "m", "n": return [6]
        case "r": return [7]
        case "s", "z": return [8]
        default: return []
        }
    }

    private static func cDigit(previous: Character?, next: Character?, isFirst: Bool) -> [UInt8] {
        guard let next else { return [8] }
        if isFirst { return "ahkloqrux".contains(next) ? [4] : [8] }
        if let previous, "sz".contains(previous) { return [8] }
        return "ahkoqux".contains(next) ? [4] : [8]
    }
}
