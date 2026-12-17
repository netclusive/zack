import Foundation
import ZackCore

/// Lists the lines term matching changes, to check texts in which no term should change anything.
enum TextMatch {
    /// For each changed line the text after the vocabulary rule (`-`) and after term matching (`+`), then a summary.
    /// Changes of the vocabulary rule alone are not reported; the app makes them already.
    static func run(lines: [String], vocabulary: Vocabulary, knownWords: (any KnownWords)?, context: RuleContext)
        -> String
    {
        let vocabularyRule = VocabularyRule(vocabulary)
        let matcher = TermMatchRule(terms: vocabulary.terms, knownWords: knownWords)
        var output: [String] = []
        var total = 0
        var changed = 0
        var exact = 0
        var similar = 0
        for line in lines where !line.trimmingCharacters(in: .whitespaces).isEmpty {
            total += 1
            let before = vocabularyRule.apply(line, context: context)
            let outcome = matcher.match(before, context: context)
            guard outcome.text != before else { continue }
            changed += 1
            exact += outcome.exact
            similar += outcome.similar
            output += ["- \(before)", "+ \(outcome.text)"]
        }
        output.append("changed \(changed) of \(total) lines (exact \(exact), similar \(similar))")
        return output.joined(separator: "\n")
    }
}
