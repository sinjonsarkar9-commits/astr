import XCTest
@testable import ASTRA_KEY

final class BNAITranslationTests: XCTestCase {
    private let promptEngine = PromptEngine()

    func testAllAIActionsProduceStrictPrompts() {
        for action in AIAction.allCases {
            let prompts = promptEngine.buildPrompts(for: action, inputText: "Test input")
            XCTAssertFalse(prompts.system.isEmpty)
            XCTAssertEqual(prompts.user, "Test input")
            XCTAssertTrue(prompts.system.contains("Output ONLY"))
        }
    }

    func testTranslationActionsBelongToBNAIMode() {
        XCTAssertEqual(AIAction.normalTranslate.mode, .banglish)
        XCTAssertEqual(AIAction.hardTranslate.mode, .banglish)
        XCTAssertTrue(AIAction.normalTranslate.isTranslation)
        XCTAssertTrue(AIAction.hardTranslate.isTranslation)
        XCTAssertFalse(AIAction.grammarCorrect.isTranslation)
        XCTAssertEqual(AIAction.normalTranslate.buttonTitle, "Normal Translate")
        XCTAssertEqual(AIAction.hardTranslate.buttonTitle, "Hard Translate")
    }

    func testNormalTranslatePromptAsksForSimpleB2English() {
        let sample = "Ami ajke onek tired, baire jete iccha kortese na."
        let request = promptEngine.createRequest(
            inputText: sample,
            action: .normalTranslate,
            modelID: AIModelCatalog.defaultGeminiModelID
        )

        XCTAssertEqual(request.action, .normalTranslate)
        XCTAssertEqual(request.userPrompt, sample)
        XCTAssertTrue(request.systemPrompt.contains("B2"))
        XCTAssertTrue(request.systemPrompt.contains("simple, natural, everyday English"))
        XCTAssertTrue(request.systemPrompt.contains("Banglish"))
        XCTAssertTrue(request.systemPrompt.contains("Never answer it"))
        XCTAssertEqual(request.maxOutputTokens, PromptEngine.defaultMaxOutputTokens)
    }

    func testHardTranslatePromptAsksForNativeIdiomaticEnglish() {
        let request = promptEngine.createRequest(
            inputText: "আমার আর ধৈর্য নেই",
            action: .hardTranslate,
            modelID: AIModelCatalog.defaultGroqModelID
        )

        XCTAssertTrue(request.systemPrompt.contains("idioms"))
        XCTAssertTrue(request.systemPrompt.contains("phrasal verbs"))
        XCTAssertTrue(request.systemPrompt.contains("Never translate literally"))
        XCTAssertGreaterThan(request.temperature, AIAction.normalTranslate.recommendedTemperature)
    }

    func testSanitizeModelOutputRemovesCodeFencesQuotesAndLabels() {
        XCTAssertEqual(PromptEngine.sanitizeModelOutput("\"Hello there\""), "Hello there")
        XCTAssertEqual(PromptEngine.sanitizeModelOutput("```\nI'm tired.\n```"), "I'm tired.")
        XCTAssertEqual(PromptEngine.sanitizeModelOutput("Translation: I'm tired."), "I'm tired.")
        XCTAssertEqual(
            PromptEngine.sanitizeModelOutput("\"Yes,\" she said, \"go\""),
            "\"Yes,\" she said, \"go\"",
            "Quotes that are part of the text are kept."
        )
    }

    @MainActor
    func testBanglishBufferTypingAndClear() {
        let proxy = MockTextDocumentProxy()
        let vm = KeyboardViewModel(proxy: proxy, hasFullAccess: true)
        vm.selectMode(.banglish)
        vm.shiftState = .lowercase

        vm.insertCharacter("a")
        vm.insertCharacter("m")
        vm.insertCharacter("i")
        vm.insertSpace()
        vm.insertCharacter("b")
        vm.insertCharacter("a")
        vm.insertCharacter("l")
        vm.handleBackspace()

        XCTAssertEqual(vm.banglishBuffer, "ami ba")
        XCTAssertEqual(proxy.buffer, "", "BN-AI stages text before AI confirmation.")

        vm.clearBanglishBuffer()
        XCTAssertEqual(vm.banglishBuffer, "")
    }

    @MainActor
    func testBNAINumberKeyTypesDigitsIntoComposer() {
        let proxy = MockTextDocumentProxy()
        let vm = KeyboardViewModel(proxy: proxy, hasFullAccess: true)
        vm.selectMode(.banglish)
        XCTAssertEqual(vm.banglishLayer, .letters)

        vm.insertCharacter("k")
        vm.insertCharacter("a")
        vm.insertCharacter("l")
        vm.insertSpace()
        vm.toggleBanglishNumbers()
        XCTAssertEqual(vm.banglishLayer, .numbers)
        vm.insertCharacter("5")
        vm.insertCharacter("0")
        vm.toggleBanglishNumbers()
        XCTAssertEqual(vm.banglishLayer, .letters)

        XCTAssertEqual(vm.banglishBuffer, "kal 50")
        XCTAssertEqual(proxy.buffer, "")

        vm.selectMode(.english)
        XCTAssertEqual(vm.banglishLayer, .letters, "Switching modes resets the 123 layer.")
    }

    @MainActor
    func testTranslateKeyTranslatesThenAppliesWithSpacing() async throws {
        let proxy = MockTextDocumentProxy(initialText: "Hey")
        let provider = DelayedStubAIProvider(providerType: .gemini, outputText: "I'm wiped out today.", delayNanoseconds: 10_000_000)
        let vm = makeTestKeyboardViewModel(proxy: proxy, provider: provider)
        vm.selectMode(.banglish)

        // Picking Hard Translate makes it the mode the Translate (return) key uses.
        vm.banglishBuffer = "ami ajke onek tired"
        vm.triggerAIAction(.hardTranslate)
        try await waitUntil { vm.hasAIPreview }
        vm.cancelAIResult()
        XCTAssertEqual(vm.preferredTranslateAction, .hardTranslate)

        vm.insertReturn()
        XCTAssertTrue(vm.isAIBusy)
        try await waitUntil { vm.hasAIPreview }
        XCTAssertEqual(provider.lastRequest?.action, .hardTranslate)
        XCTAssertEqual(vm.editablePreviewText, "I'm wiped out today.")
        XCTAssertEqual(proxy.buffer, "Hey", "Nothing is inserted before the user confirms.")

        // Second tap on the Translate key applies the shown translation.
        vm.insertReturn()
        XCTAssertEqual(proxy.buffer, "Hey I'm wiped out today.")
        XCTAssertEqual(vm.banglishBuffer, "")
        XCTAssertEqual(vm.aiState, .idle)
    }

    @MainActor
    func testEmptyComposerTranslatesCurrentBanglaLineInTextField() async throws {
        let proxy = MockTextDocumentProxy(initialText: "আমি কাল তোমাকে ফোন করবো।")
        proxy.deletesUnicodeScalars = true
        let provider = DelayedStubAIProvider(providerType: .gemini, outputText: "I'll call you tomorrow.", delayNanoseconds: 10_000_000)
        let vm = makeTestKeyboardViewModel(proxy: proxy, provider: provider)
        vm.selectMode(.banglish)

        vm.triggerAIAction(.normalTranslate)
        try await waitUntil { vm.hasAIPreview }
        XCTAssertEqual(provider.lastRequest?.inputText, "আমি কাল তোমাকে ফোন করবো।")

        vm.applyAIResult()
        XCTAssertEqual(proxy.buffer, "I'll call you tomorrow.")
    }

    @MainActor
    func testSwitchingModeDiscardsInFlightTranslation() async throws {
        let proxy = MockTextDocumentProxy()
        let provider = DelayedStubAIProvider(providerType: .gemini, outputText: "Late result", delayNanoseconds: 200_000_000)
        let vm = makeTestKeyboardViewModel(proxy: proxy, provider: provider)
        vm.selectMode(.banglish)
        vm.banglishBuffer = "kemon acho"

        vm.triggerAIAction(.normalTranslate)
        XCTAssertTrue(vm.isAIBusy)
        vm.selectMode(.english)
        XCTAssertEqual(vm.aiState, .idle)

        try await Task.sleep(nanoseconds: 400_000_000)
        XCTAssertEqual(vm.aiState, .idle, "A cancelled request must not show up in the other mode.")
        XCTAssertEqual(proxy.buffer, "")
    }

    @MainActor
    func testEditingComposerInvalidatesShownTranslation() async throws {
        let proxy = MockTextDocumentProxy()
        let provider = DelayedStubAIProvider(providerType: .gemini, outputText: "How are you?", delayNanoseconds: 10_000_000)
        let vm = makeTestKeyboardViewModel(proxy: proxy, provider: provider)
        vm.selectMode(.banglish)
        vm.banglishBuffer = "kemon acho"

        vm.triggerAIAction(.normalTranslate)
        try await waitUntil { vm.hasAIPreview }

        vm.insertCharacter("?")
        XCTAssertEqual(vm.aiState, .idle)
        XCTAssertEqual(vm.banglishBuffer, "kemon acho?")
    }
}
