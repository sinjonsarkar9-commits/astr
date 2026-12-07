import Foundation

/// Provider-independent interface for AI text transformation clients.
public protocol AIProviderProtocol: Sendable {
    var providerType: AIProviderType { get }

    /// Executes a text transformation request using the provided API key.
    func generate(request: AIRequest, apiKey: String, timeoutSeconds: Double) async throws -> AIResponse

    /// Verifies that the supplied API key and model are valid and reachable.
    func testConnection(apiKey: String, modelID: String, timeoutSeconds: Double) async throws -> String
}
