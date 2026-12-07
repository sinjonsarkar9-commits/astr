import XCTest
@testable import ASTRA_KEY

final class AIProviderClientTests: XCTestCase {
    override func tearDown() {
        MockURLProtocol.requestHandler = nil
        super.tearDown()
    }

    func testGeminiClientSuccessParsesCandidateAndSendsHeader() async throws {
        let session = MockURLProtocol.makeMockSession()
        let client = GeminiAPIClient(session: session)

        MockURLProtocol.requestHandler = { request in
            XCTAssertEqual(request.value(forHTTPHeaderField: "x-goog-api-key"), "test-gemini-key")
            XCTAssertTrue(request.url?.absoluteString.contains("gemini-3.5-flash-lite:generateContent") == true)
            let json = """
            {"candidates":[{"content":{"parts":[{"text":"Lowkey not going out today, too tired."}]}}]}
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        }

        let req = PromptEngine().createRequest(
            inputText: "I am too tired to go out today.",
            action: .tiktokSlang,
            modelID: "gemini-3.5-flash-lite"
        )
        let result = try await client.generate(request: req, apiKey: "test-gemini-key", timeoutSeconds: 10)
        XCTAssertEqual(result.provider, .gemini)
        XCTAssertEqual(result.outputText, "Lowkey not going out today, too tired.")
    }

    func testGeminiClientMapsInvalidAPIKeyError() async {
        let session = MockURLProtocol.makeMockSession()
        let client = GeminiAPIClient(session: session)

        MockURLProtocol.requestHandler = { request in
            let json = """
            {"error":{"code":400,"message":"API key not valid. Please pass a valid API key.","status":"INVALID_ARGUMENT"}}
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        }

        let req = PromptEngine().createRequest(inputText: "hi", action: .grammarCorrect, modelID: "gemini-3.5-flash-lite")
        do {
            _ = try await client.generate(request: req, apiKey: "bad-key", timeoutSeconds: 10)
            XCTFail("Expected invalidAPIKey error")
        } catch let error as AIError {
            XCTAssertEqual(error, .invalidAPIKey(.gemini))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testGroqClientSuccessParsesCompletionAndSendsBearerToken() async throws {
        let session = MockURLProtocol.makeMockSession()
        let client = GroqAPIClient(session: session)

        MockURLProtocol.requestHandler = { request in
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-groq-key")
            XCTAssertEqual(request.url?.absoluteString, "https://api.groq.com/openai/v1/chat/completions")
            let json = """
            {"choices":[{"message":{"role":"assistant","content":"I'm very tired today, so I don't feel like going out."}}]}
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        }

        let req = PromptEngine().createRequest(
            inputText: "Ami ajke onek tired, baire jete iccha kortese na.",
            action: .normalTranslate,
            modelID: "openai/gpt-oss-20b"
        )
        let result = try await client.generate(request: req, apiKey: "test-groq-key", timeoutSeconds: 10)
        XCTAssertEqual(result.provider, .groq)
        XCTAssertEqual(result.outputText, "I'm very tired today, so I don't feel like going out.")
    }

    func testGroqClientReportsEmptyCompletionWhenContentIsNull() async {
        let session = MockURLProtocol.makeMockSession()
        let client = GroqAPIClient(session: session)

        MockURLProtocol.requestHandler = { request in
            let json = """
            {"choices":[{"message":{"role":"assistant","content":null}}]}
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        }

        let req = PromptEngine().createRequest(inputText: "ami valo achi", action: .hardTranslate, modelID: "openai/gpt-oss-120b")
        do {
            _ = try await client.generate(request: req, apiKey: "gsk_test", timeoutSeconds: 10)
            XCTFail("Expected invalidResponse error")
        } catch let error as AIError {
            XCTAssertEqual(error, .invalidResponse(.groq, detail: "Model returned an empty completion."))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testGeminiClientIgnoresThoughtPartsAndReportsMaxTokens() async throws {
        let session = MockURLProtocol.makeMockSession()
        let client = GeminiAPIClient(session: session)
        let req = PromptEngine().createRequest(inputText: "Tumi kemon acho?", action: .normalTranslate, modelID: "gemini-3.5-flash-lite")

        MockURLProtocol.requestHandler = { request in
            let json = """
            {"candidates":[{"content":{"parts":[{"text":"Thinking about it...","thought":true},{"text":"How are you?"}]},"finishReason":"STOP"}]}
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        }
        let ok = try await client.generate(request: req, apiKey: "k", timeoutSeconds: 10)
        XCTAssertEqual(ok.outputText, "How are you?")

        MockURLProtocol.requestHandler = { request in
            let json = """
            {"candidates":[{"content":{"parts":[]},"finishReason":"MAX_TOKENS"}]}
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        }
        do {
            _ = try await client.generate(request: req, apiKey: "k", timeoutSeconds: 10)
            XCTFail("Expected MAX_TOKENS error")
        } catch let error as AIError {
            guard case .invalidResponse(.gemini, let detail) = error else {
                return XCTFail("Unexpected error: \(error)")
            }
            XCTAssertTrue(detail.contains("output tokens"))
        }
    }

    func testGroqClientMapsRateLimit429WithRetryAfter() async {
        let session = MockURLProtocol.makeMockSession()
        let client = GroqAPIClient(session: session)

        MockURLProtocol.requestHandler = { request in
            let json = """
            {"error":{"message":"Rate limit reached","type":"rate_limit_error"}}
            """
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 429,
                httpVersion: nil,
                headerFields: ["Retry-After": "12"]
            )!
            return (response, Data(json.utf8))
        }

        let req = PromptEngine().createRequest(inputText: "test", action: .grammarCorrect, modelID: "openai/gpt-oss-20b")
        do {
            _ = try await client.generate(request: req, apiKey: "gsk_test", timeoutSeconds: 10)
            XCTFail("Expected rateLimited error")
        } catch let error as AIError {
            XCTAssertEqual(error, .rateLimited(.groq, retryAfterSeconds: 12))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testOrchestratorFallsBackFromPrimaryToSecondaryOnFailure() async throws {
        let keychain = InMemoryKeychainStore()
        try keychain.saveAPIKey("gemini-key", for: .gemini)
        try keychain.saveAPIKey("groq-key", for: .groq)

        let failingGemini = StubAIProvider(providerType: .gemini, result: .failure(AIError.rateLimited(.gemini, retryAfterSeconds: 30)))
        let succeedingGroq = StubAIProvider(
            providerType: .groq,
            result: .success(AIResponse(outputText: "Fixed sentence.", provider: .groq, modelID: "openai/gpt-oss-20b", latencyMs: 110))
        )

        let suite = UserDefaults(suiteName: "com.astrakey.tests.fallback")!
        let storage = AppGroupStorage(userDefaults: suite)
        let orchestrator = AIOrchestrator(
            geminiClient: failingGemini,
            groqClient: succeedingGroq,
            keychain: keychain,
            storage: storage
        )

        var settings = AppSettings()
        settings.routingMode = .primaryWithFallback
        settings.primaryProvider = .gemini
        settings.enableSecondaryFallback = true

        let response = try await orchestrator.process(text: "fix this", action: .grammarCorrect, settings: settings)
        XCTAssertEqual(response.provider, .groq)
        XCTAssertTrue(response.usedFallback)
        XCTAssertEqual(failingGemini.callCount, 1)
        XCTAssertEqual(succeedingGroq.callCount, 1)
    }

    // MARK: - Groq reasoning models

    private func encodedGroqPayload(model: String) throws -> [String: Any] {
        let req = PromptEngine().createRequest(inputText: "kemon acho", action: .normalTranslate, modelID: model)
        let data = try JSONEncoder().encode(GroqAPIClient.makePayload(for: req))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    func testGroqPayloadUsesLowReasoningForGPTOSSAndMaxCompletionTokens() throws {
        let json = try encodedGroqPayload(model: "openai/gpt-oss-120b")
        XCTAssertEqual(json["reasoning_effort"] as? String, "low")
        XCTAssertEqual(json["include_reasoning"] as? Bool, false)
        XCTAssertNil(json["reasoning_format"], "include_reasoning and reasoning_format can't be sent together.")
        XCTAssertEqual(json["max_completion_tokens"] as? Int, PromptEngine.defaultMaxOutputTokens)
        XCTAssertNil(json["max_tokens"], "max_tokens is deprecated on Groq.")
    }

    func testGroqPayloadTurnsOffQwenThinking() throws {
        let json = try encodedGroqPayload(model: "qwen/qwen3.8-27b")
        XCTAssertEqual(json["reasoning_effort"] as? String, "none")
        XCTAssertEqual(json["reasoning_format"] as? String, "hidden")
        XCTAssertNil(json["include_reasoning"])
    }

    func testGroqPayloadOmitsReasoningForOtherModels() throws {
        let json = try encodedGroqPayload(model: "some-custom-model")
        XCTAssertNil(json["reasoning_effort"])
        XCTAssertNil(json["include_reasoning"])
        XCTAssertNil(json["reasoning_format"])
    }

    func testGroqClientExplainsWhenTokensRanOut() async {
        let session = MockURLProtocol.makeMockSession()
        let client = GroqAPIClient(session: session)

        MockURLProtocol.requestHandler = { request in
            let json = """
            {"choices":[{"message":{"role":"assistant","content":""},"finish_reason":"length"}]}
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        }

        let req = PromptEngine().createRequest(inputText: "ami valo achi", action: .normalTranslate, modelID: "openai/gpt-oss-20b")
        do {
            _ = try await client.generate(request: req, apiKey: "gsk_test", timeoutSeconds: 10)
            XCTFail("Expected invalidResponse error")
        } catch let error as AIError {
            XCTAssertEqual(error, .invalidResponse(.groq, detail: "The model ran out of output tokens. Try a shorter text."))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testSanitizeRemovesThinkBlocks() {
        XCTAssertEqual(PromptEngine.sanitizeModelOutput("<think>user wants English</think>
I'm fine."), "I'm fine.")
        XCTAssertEqual(PromptEngine.sanitizeModelOutput("<think>still thinking..."), "")
    }

    func testOrchestratorFallsBackWhenPrimaryReturnsEmptyCompletion() async throws {
        let keychain = InMemoryKeychainStore()
        try keychain.saveAPIKey("gemini-key", for: .gemini)
        try keychain.saveAPIKey("groq-key", for: .groq)

        let emptyGroq = StubAIProvider(
            providerType: .groq,
            result: .failure(AIError.invalidResponse(.groq, detail: "Model returned an empty completion."))
        )
        let workingGemini = StubAIProvider(
            providerType: .gemini,
            result: .success(AIResponse(outputText: "I'm fine.", provider: .gemini, modelID: "gemini-3.5-flash-lite", latencyMs: 90))
        )

        let suite = UserDefaults(suiteName: "com.astrakey.tests.emptyfallback")!
        let orchestrator = AIOrchestrator(
            geminiClient: workingGemini,
            groqClient: emptyGroq,
            keychain: keychain,
            storage: AppGroupStorage(userDefaults: suite)
        )

        var settings = AppSettings()
        settings.routingMode = .primaryWithFallback
        settings.primaryProvider = .groq
        settings.enableSecondaryFallback = true

        let response = try await orchestrator.process(text: "ami valo achi", action: .normalTranslate, settings: settings)
        XCTAssertEqual(response.outputText, "I'm fine.")
        XCTAssertTrue(response.usedFallback)
    }
}
