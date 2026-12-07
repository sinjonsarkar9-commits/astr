import Foundation
import UIKit
import XCTest
@testable import ASTRA_KEY

final class MockTextDocumentProxy: TextDocumentProxyProtocol {
    var buffer: String
    var selectedText: String?
    var isSecureTextEntry: Bool = false
    var textContentType: UITextContentType? = nil
    var keyboardType: UIKeyboardType = .default
    var returnKeyType: UIReturnKeyType = .default
    var cursorOffsetCalls: [Int] = []
    /// Simulates iOS deleting Bangla vowel signs / hasanta one Unicode scalar at a time.
    var deletesUnicodeScalars = false

    init(initialText: String = "") {
        self.buffer = initialText
    }

    var documentContextBeforeInput: String? { buffer }
    var documentContextAfterInput: String? { nil }

    func insertText(_ text: String) {
        if let selected = selectedText, !selected.isEmpty, let range = buffer.range(of: selected) {
            buffer.replaceSubrange(range, with: text)
            selectedText = nil
        } else {
            buffer.append(text)
        }
    }

    func deleteBackward() {
        guard !buffer.isEmpty else { return }
        if deletesUnicodeScalars {
            var scalars = buffer.unicodeScalars
            scalars.removeLast()
            buffer = String(scalars)
        } else {
            buffer.removeLast()
        }
    }

    func adjustTextPosition(byCharacterOffset offset: Int) {
        cursorOffsetCalls.append(offset)
    }
}

final class InMemoryKeychainStore: KeychainStoring, @unchecked Sendable {
    private var store: [AIProviderType: String] = [:]

    func saveAPIKey(_ key: String, for provider: AIProviderType) throws {
        store[provider] = key
    }

    func loadAPIKey(for provider: AIProviderType) -> String? {
        store[provider]
    }

    func deleteAPIKey(for provider: AIProviderType) throws {
        store.removeValue(forKey: provider)
    }

    func hasAPIKey(for provider: AIProviderType) -> Bool {
        guard let value = store[provider] else { return false }
        return !value.isEmpty
    }
}

final class MockURLProtocol: URLProtocol {
    static var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let handler = Self.requestHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}

    static func makeMockSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: config)
    }
}

final class StubAIProvider: AIProviderProtocol, @unchecked Sendable {
    let providerType: AIProviderType
    var result: Result<AIResponse, Error>
    private(set) var callCount = 0

    init(providerType: AIProviderType, result: Result<AIResponse, Error>) {
        self.providerType = providerType
        self.result = result
    }

    func generate(request: AIRequest, apiKey: String, timeoutSeconds: Double) async throws -> AIResponse {
        callCount += 1
        return try result.get()
    }

    func testConnection(apiKey: String, modelID: String, timeoutSeconds: Double) async throws -> String {
        callCount += 1
        _ = try result.get()
        return "OK"
    }
}

/// Provider stub that answers after a delay, to test cancellation and mode switching.
final class DelayedStubAIProvider: AIProviderProtocol, @unchecked Sendable {
    let providerType: AIProviderType
    let outputText: String
    let delayNanoseconds: UInt64
    private(set) var lastRequest: AIRequest?

    init(providerType: AIProviderType, outputText: String, delayNanoseconds: UInt64 = 150_000_000) {
        self.providerType = providerType
        self.outputText = outputText
        self.delayNanoseconds = delayNanoseconds
    }

    func generate(request: AIRequest, apiKey: String, timeoutSeconds: Double) async throws -> AIResponse {
        lastRequest = request
        try await Task.sleep(nanoseconds: delayNanoseconds)
        return AIResponse(outputText: outputText, provider: providerType, modelID: request.modelID, latencyMs: 5)
    }

    func testConnection(apiKey: String, modelID: String, timeoutSeconds: Double) async throws -> String {
        "OK"
    }
}

/// Builds a keyboard view model wired to stub providers and isolated storage.
@MainActor
func makeTestKeyboardViewModel(
    proxy: MockTextDocumentProxy,
    provider: AIProviderProtocol
) -> KeyboardViewModel {
    let keychain = InMemoryKeychainStore()
    try? keychain.saveAPIKey("test-key", for: .gemini)
    try? keychain.saveAPIKey("test-key", for: .groq)
    let suiteName = "com.astrakey.tests.vm.\(UUID().uuidString)"
    let storage = AppGroupStorage(userDefaults: UserDefaults(suiteName: suiteName)!)
    let orchestrator = AIOrchestrator(geminiClient: provider, groqClient: provider, keychain: keychain, storage: storage)
    return KeyboardViewModel(proxy: proxy, orchestrator: orchestrator, storage: storage, hasFullAccess: true)
}

/// Polls until `condition` is true (or fails the test after `timeout` seconds).
@MainActor
func waitUntil(timeout: TimeInterval = 3, _ condition: () -> Bool) async throws {
    let deadline = Date().addingTimeInterval(timeout)
    while !condition() {
        if Date() > deadline {
            XCTFail("Timed out waiting for condition")
            return
        }
        try await Task.sleep(nanoseconds: 10_000_000)
    }
}
