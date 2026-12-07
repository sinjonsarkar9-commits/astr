import XCTest
@testable import ASTRA_KEY

final class EnglishTypingTests: XCTestCase {
    private let engine = EnglishTextEngine()

    func testAutoCapitalizeAtStartAndAfterSentence() {
        XCTAssertTrue(engine.shouldAutoCapitalize(contextBeforeInput: nil))
        XCTAssertTrue(engine.shouldAutoCapitalize(contextBeforeInput: ""))
        XCTAssertTrue(engine.shouldAutoCapitalize(contextBeforeInput: "Hello world. "))
        XCTAssertTrue(engine.shouldAutoCapitalize(contextBeforeInput: "Wait! "))
        XCTAssertFalse(engine.shouldAutoCapitalize(contextBeforeInput: "Hello "))
        XCTAssertFalse(engine.shouldAutoCapitalize(contextBeforeInput: "Hello"))
    }

    func testCurrentWordExtraction() {
        XCTAssertEqual(engine.currentWord(in: "Hello wor"), "wor")
        XCTAssertEqual(engine.currentWord(in: "don'"), "don'")
        XCTAssertEqual(engine.currentWord(in: "Hello "), "")
    }

    func testLocalSuggestionsMatchPrefixAndPreserveCase() {
        let lowerSuggestions = engine.suggestions(for: "tom")
        XCTAssertTrue(lowerSuggestions.contains("tomorrow"))

        let capSuggestions = engine.suggestions(for: "Tom")
        XCTAssertTrue(capSuggestions.contains("Tomorrow"))
    }

    func testDoubleSpacePeriodCondition() {
        XCTAssertTrue(engine.shouldConvertDoubleSpaceToPeriod(contextBeforeInput: "Hello "))
        XCTAssertFalse(engine.shouldConvertDoubleSpaceToPeriod(contextBeforeInput: "Hello. "))
        XCTAssertFalse(engine.shouldConvertDoubleSpaceToPeriod(contextBeforeInput: " "))
    }

    @MainActor
    func testEnglishTypingAndShiftStateInViewModel() {
        let proxy = MockTextDocumentProxy()
        let vm = KeyboardViewModel(proxy: proxy, hasFullAccess: true)
        vm.selectMode(.english)
        vm.shiftState = .shifted

        vm.insertCharacter("h")
        XCTAssertEqual(proxy.buffer, "H")
        XCTAssertEqual(vm.shiftState, .lowercase)

        vm.insertCharacter("i")
        XCTAssertEqual(proxy.buffer, "Hi")
    }
}
