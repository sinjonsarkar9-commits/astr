import Foundation
import UIKit

/// Bridges UIKit's UITextDocumentProxy to TextDocumentProxyProtocol for clean MVVM & unit testing.
/// The provider may return nil (e.g. while the input view controller is being torn down);
/// every call then becomes a safe no-op instead of crashing the keyboard.
public final class DocumentProxyAdapter: TextDocumentProxyProtocol {
    private let proxyProvider: () -> UITextDocumentProxy?

    public init(proxyProvider: @escaping () -> UITextDocumentProxy?) {
        self.proxyProvider = proxyProvider
    }

    private var proxy: UITextDocumentProxy? {
        proxyProvider()
    }

    public var documentContextBeforeInput: String? {
        proxy?.documentContextBeforeInput
    }

    public var documentContextAfterInput: String? {
        proxy?.documentContextAfterInput
    }

    public var selectedText: String? {
        proxy?.selectedText
    }

    public var isSecureTextEntry: Bool {
        proxy?.isSecureTextEntry ?? false
    }

    public var textContentType: UITextContentType? {
        proxy?.textContentType ?? nil
    }

    public var keyboardType: UIKeyboardType {
        proxy?.keyboardType ?? .default
    }

    public var returnKeyType: UIReturnKeyType {
        proxy?.returnKeyType ?? .default
    }

    public func insertText(_ text: String) {
        proxy?.insertText(text)
    }

    public func deleteBackward() {
        proxy?.deleteBackward()
    }

    public func adjustTextPosition(byCharacterOffset offset: Int) {
        proxy?.adjustTextPosition(byCharacterOffset: offset)
    }
}

/// Helper for extracting target text and safely applying confirmed AI replacements.
public enum DocumentTextManipulator {
    public struct TargetContext: Equatable {
        public let text: String
        public let isSelection: Bool
        /// The exact text immediately before the cursor that the AI result replaces.
        public let segmentToReplace: String

        public var charactersBeforeCursorToReplace: Int { segmentToReplace.count }

        public init(text: String, isSelection: Bool, segmentToReplace: String) {
            self.text = text
            self.isSelection = isSelection
            self.segmentToReplace = segmentToReplace
        }
    }

    /// Extracts either the user's selected text or the active paragraph/sentence before the cursor.
    public static func extractTargetText(from proxy: TextDocumentProxyProtocol) -> TargetContext? {
        if let selected = proxy.selectedText?.trimmingCharacters(in: .whitespacesAndNewlines), !selected.isEmpty {
            return TargetContext(text: selected, isSelection: true, segmentToReplace: "")
        }

        guard let before = proxy.documentContextBeforeInput, !before.isEmpty else {
            return nil
        }

        // Take the active line / paragraph before the cursor so we don't replace unrelated earlier paragraphs.
        var segment: Substring
        if let lastNewline = before.lastIndex(of: "\n") {
            segment = before[before.index(after: lastNewline)...]
        } else {
            segment = before[...]
        }

        // Keep the line's leading indentation in the document; only replace the actual text.
        while let first = segment.first, first.isWhitespace {
            segment = segment.dropFirst()
        }

        let trimmed = segment.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        return TargetContext(text: trimmed, isSelection: false, segmentToReplace: String(segment))
    }

    /// Replaces the previously extracted context with confirmed AI output.
    public static func applyReplacement(_ replacement: String, target: TargetContext?, to proxy: TextDocumentProxyProtocol) {
        guard let target else {
            proxy.insertText(replacement)
            return
        }

        if target.isSelection {
            // Inserting directly replaces the active selection in UITextDocumentProxy.
            proxy.insertText(replacement)
            return
        }

        deleteBackward(segment: target.segmentToReplace, from: proxy)
        proxy.insertText(replacement)
    }

    /// Deletes exactly `segment` from before the cursor.
    ///
    /// iOS does not delete one Swift `Character` per `deleteBackward()` for every script: for
    /// Bangla it often removes a vowel sign or hasanta on its own (e.g. "কি" needs two deletes).
    /// Counting Swift characters therefore left fragments of the original Bangla text behind
    /// after applying a translation. Here we measure how much each delete actually removed and
    /// keep going until the whole segment is gone, falling back to one character per delete
    /// when the host app doesn't expose the updated context.
    static func deleteBackward(segment: String, from proxy: TextDocumentProxyProtocol) {
        var remaining = segment.utf16.count
        guard remaining > 0 else { return }

        // Upper bound: one delete can never remove less than one Unicode scalar.
        var budget = segment.unicodeScalars.count
        var previousContext = proxy.documentContextBeforeInput ?? ""
        var remainingCharacters = Array(segment)

        while remaining > 0 && budget > 0 {
            proxy.deleteBackward()
            budget -= 1

            let currentContext = proxy.documentContextBeforeInput ?? ""
            let removedUnits = previousContext.utf16.count - currentContext.utf16.count
            let contextShrankAsExpected = removedUnits > 0
                // Compare UTF-16 units: String.hasPrefix compares whole grapheme clusters,
                // so "কি".hasPrefix("ক") is false even though "ক" is what remains.
                && previousContext.utf16.starts(with: currentContext.utf16)
                && removedUnits <= remaining

            if contextShrankAsExpected {
                remaining -= removedUnits
                // Keep the character fallback roughly in sync.
                var units = removedUnits
                while units > 0, let last = remainingCharacters.last {
                    let lastUnits = String(last).utf16.count
                    if lastUnits > units { break }
                    units -= lastUnits
                    remainingCharacters.removeLast()
                }
            } else {
                // Context not observable (or the host shifted its context window):
                // assume one whole character was removed.
                guard let last = remainingCharacters.popLast() else { break }
                remaining -= String(last).utf16.count
            }
            previousContext = currentContext
        }
    }
}
