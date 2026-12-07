import Foundation

/// Lightweight offline English typing helpers: auto-capitalization, double-space period,
/// current word extraction, and fast local suggestions.
public struct EnglishTextEngine: Sendable {
    private static let commonVocabulary: [String] = [
        "the", "that", "this", "there", "their", "they", "them", "then", "than", "thanks", "thank",
        "today", "tomorrow", "tonight", "together", "tired", "time", "think", "thing", "through",
        "about", "actually", "after", "again", "always", "almost", "already", "around", "awesome",
        "because", "before", "better", "between", "bring", "busy", "building",
        "can't", "could", "coming", "check", "chill", "cool", "coffee",
        "don't", "doing", "done", "definitely", "dinner", "different",
        "everyone", "everything", "excited", "evening", "enough", "example",
        "friend", "friends", "feeling", "finished", "finally", "funny",
        "going", "good", "great", "getting", "guess", "guys",
        "have", "having", "hello", "here", "happy", "home", "honestly", "hopefully",
        "I'm", "I've", "I'll", "idea", "important", "instead", "interesting",
        "just", "join", "joke",
        "know", "keep", "kind", "kinda",
        "like", "later", "little", "looking", "love", "literally", "lowkey",
        "make", "maybe", "meeting", "message", "minute", "morning", "movie", "much",
        "need", "never", "next", "nice", "night", "nothing", "now",
        "okay", "only", "outside", "other",
        "people", "please", "pretty", "probably", "project", "phone",
        "quick", "quite",
        "really", "ready", "right", "remember", "reply",
        "sorry", "sounds", "something", "someone", "still", "sure", "start", "sleep",
        "very", "video", "vibe",
        "want", "what", "when", "where", "which", "while", "with", "work", "working", "would", "won't",
        "yeah", "yesterday", "you're", "your", "yours"
    ]

    public init() {}

    /// Determines whether auto-capitalization should engage based on context before cursor.
    public func shouldAutoCapitalize(contextBeforeInput: String?) -> Bool {
        guard let context = contextBeforeInput, !context.isEmpty else {
            return true
        }
        let trimmedTrailingSpaces = context.replacingOccurrences(of: "[ \\t]+$", with: "", options: .regularExpression)
        if trimmedTrailingSpaces.isEmpty {
            return true
        }
        if context.hasSuffix("\n") {
            return true
        }
        guard let lastChar = trimmedTrailingSpaces.last else { return true }
        let sentenceTerminators: Set<Character> = [".", "!", "?", "।"]
        return sentenceTerminators.contains(lastChar) && context.hasSuffix(" ")
    }

    /// Extracts the current partial word immediately preceding the cursor.
    public func currentWord(in contextBeforeInput: String?) -> String {
        guard let context = contextBeforeInput, !context.isEmpty else { return "" }
        var result = ""
        for char in context.reversed() {
            if char.isLetter || char == "'" {
                result.append(char)
            } else {
                break
            }
        }
        return String(result.reversed())
    }

    /// Returns up to 3 offline prefix suggestions for the currently typed English word.
    public func suggestions(for contextBeforeInput: String?, limit: Int = 3) -> [String] {
        let word = currentWord(in: contextBeforeInput)
        guard !word.isEmpty else {
            return ["I'm", "Hey", "Thanks"]
        }
        let lower = word.lowercased()
        let matches = Self.commonVocabulary.filter { candidate in
            let candidateLower = candidate.lowercased()
            return candidateLower.hasPrefix(lower) && candidateLower != lower
        }
        let preserveCap = word.first?.isUppercase == true
        return Array(matches.prefix(limit)).map { match in
            if preserveCap, let first = match.first {
                return first.uppercased() + match.dropFirst()
            }
            return match
        }
    }

    /// Checks whether a double-space should be converted into ". ".
    public func shouldConvertDoubleSpaceToPeriod(contextBeforeInput: String?) -> Bool {
        guard let context = contextBeforeInput, context.count >= 2 else { return false }
        guard context.hasSuffix(" ") else { return false }
        let beforeSpace = context.dropLast()
        guard let lastChar = beforeSpace.last else { return false }
        return lastChar.isLetter || lastChar.isNumber
    }
}
