import XCTest
@testable import ASTRA_KEY

final class KeyboardLayoutAndProxyTests: XCTestCase {
    func testDocumentTextManipulatorExtractsAndReplacesActiveLine() {
        let proxy = MockTextDocumentProxy(initialText: "First paragraph\nSecond line draft")
        let target = DocumentTextManipulator.extractTargetText(from: proxy)

        XCTAssertEqual(target?.text, "Second line draft")
        XCTAssertEqual(target?.isSelection, false)

        DocumentTextManipulator.applyReplacement("Second line polished.", target: target, to: proxy)
        XCTAssertEqual(proxy.buffer, "First paragraph\nSecond line polished.")
    }

    func testDocumentTextManipulatorPrioritizesSelectedText() {
        let proxy = MockTextDocumentProxy(initialText: "Hello bad world")
        proxy.selectedText = "bad"
        let target = DocumentTextManipulator.extractTargetText(from: proxy)

        XCTAssertEqual(target?.text, "bad")
        XCTAssertEqual(target?.isSelection, true)

        DocumentTextManipulator.applyReplacement("great", target: target, to: proxy)
        XCTAssertEqual(proxy.buffer, "Hello great world")
    }

    @MainActor
    func testKeyboardDeletionAndModeCycling() {
        let proxy = MockTextDocumentProxy()
        let vm = KeyboardViewModel(proxy: proxy, hasFullAccess: true)

        vm.selectMode(.english)
        vm.shiftState = .lowercase
        vm.insertCharacter("a")
        vm.insertCharacter("b")
        vm.handleBackspace()
        XCTAssertEqual(proxy.buffer, "a")

        XCTAssertEqual(KeyboardMode.allCases, [.english, .banglish], "The Bangla keyboard mode was removed.")
        XCTAssertEqual(KeyboardMode.english.nextMode, .banglish)
        XCTAssertEqual(KeyboardMode.banglish.nextMode, .english)
    }

    func testReplacementRemovesWholeBanglaLineWhenIOSDeletesPerScalar() {
        // iOS removes Bangla vowel signs separately, so one Swift Character can need several deletes.
        let proxy = MockTextDocumentProxy(initialText: "Hello\nআমি কি করবো")
        proxy.deletesUnicodeScalars = true

        let target = DocumentTextManipulator.extractTargetText(from: proxy)
        XCTAssertEqual(target?.text, "আমি কি করবো")

        DocumentTextManipulator.applyReplacement("What should I do?", target: target, to: proxy)
        XCTAssertEqual(proxy.buffer, "Hello\nWhat should I do?")
    }

    func testReplacementKeepsLineIndentation() {
        let proxy = MockTextDocumentProxy(initialText: "List:\n  ami jabo")
        let target = DocumentTextManipulator.extractTargetText(from: proxy)
        DocumentTextManipulator.applyReplacement("I'll go.", target: target, to: proxy)
        XCTAssertEqual(proxy.buffer, "List:\n  I'll go.")
    }
}
