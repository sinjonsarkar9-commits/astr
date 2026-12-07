import Foundation

/// Native URLSession client for the official Google Gemini REST API.
/// Endpoint: POST https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent
/// Authentication: x-goog-api-key header (key is never placed in URL query strings).
public final class GeminiAPIClient: AIProviderProtocol, @unchecked Sendable {
    public let providerType: AIProviderType = .gemini

    private let session: URLSession
    private let baseURL: String

    public init(
        session: URLSession = .shared,
        baseURL: String = "https://generativelanguage.googleapis.com/v1beta"
    ) {
        self.session = session
        self.baseURL = baseURL
    }

    public func generate(request: AIRequest, apiKey: String, timeoutSeconds: Double) async throws -> AIResponse {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw AIError.missingAPIKey(.gemini)
        }

        let encodedModel = request.modelID.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? request.modelID
        guard let url = URL(string: "\(baseURL)/models/\(encodedModel):generateContent") else {
            throw AIError.unsupportedModel(.gemini, modelID: request.modelID)
        }

        var urlRequest = URLRequest(url: url, timeoutInterval: timeoutSeconds)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue(trimmedKey, forHTTPHeaderField: "x-goog-api-key")

        let payload = GeminiGenerateRequest(
            systemInstruction: GeminiContent(role: nil, parts: [GeminiPart(text: request.systemPrompt)]),
            contents: [GeminiContent(role: "user", parts: [GeminiPart(text: request.userPrompt)])],
            generationConfig: GeminiGenerationConfig(
                temperature: request.temperature,
                maxOutputTokens: request.maxOutputTokens
            )
        )

        urlRequest.httpBody = try JSONEncoder().encode(payload)

        let startTime = Date()
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch let urlError as URLError {
            if urlError.code == .timedOut {
                throw AIError.timeout(.gemini)
            }
            if urlError.code == .notConnectedToInternet || urlError.code == .networkConnectionLost {
                throw AIError.noInternetConnection
            }
            throw AIError.networkFailure(urlError.localizedDescription)
        } catch {
            throw AIError.networkFailure(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIError.invalidResponse(.gemini, detail: "Non-HTTP response received.")
        }

        if !(200...299).contains(httpResponse.statusCode) {
            throw mapHTTPError(statusCode: httpResponse.statusCode, data: data, modelID: request.modelID)
        }

        let decoded: GeminiGenerateResponse
        do {
            decoded = try JSONDecoder().decode(GeminiGenerateResponse.self, from: data)
        } catch {
            throw AIError.invalidResponse(.gemini, detail: "Failed to parse JSON payload.")
        }

        let candidate = decoded.candidates?.first
        let visibleParts = candidate?.content?.parts?.filter { $0.thought != true } ?? []
        let rawText = visibleParts.compactMap(\.text).joined()
        guard !rawText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            if let blockReason = decoded.promptFeedback?.blockReason {
                throw AIError.invalidResponse(.gemini, detail: "Request was blocked (\(blockReason)).")
            }
            if candidate?.finishReason == "MAX_TOKENS" {
                throw AIError.invalidResponse(.gemini, detail: "The model ran out of output tokens. Try a shorter text or a Flash-Lite model.")
            }
            throw AIError.invalidResponse(.gemini, detail: "Model returned an empty completion.")
        }

        let cleaned = PromptEngine.sanitizeModelOutput(rawText)
        let latencyMs = Int(Date().timeIntervalSince(startTime) * 1000)

        return AIResponse(
            outputText: cleaned,
            provider: .gemini,
            modelID: request.modelID,
            latencyMs: latencyMs,
            usedFallback: false
        )
    }

    public func testConnection(apiKey: String, modelID: String, timeoutSeconds: Double) async throws -> String {
        let pingRequest = AIRequest(
            inputText: "ok",
            action: .grammarCorrect,
            systemPrompt: "Reply with exactly: OK",
            userPrompt: "Health check",
            modelID: modelID,
            temperature: 0.0,
            // Thinking models need room to think before answering; 16 tokens was too few.
            maxOutputTokens: 1024
        )
        let result = try await generate(request: pingRequest, apiKey: apiKey, timeoutSeconds: timeoutSeconds)
        return "Connected to \(result.modelID) (\(result.latencyMs) ms)"
    }

    private func mapHTTPError(statusCode: Int, data: Data, modelID: String) -> AIError {
        let parsed = try? JSONDecoder().decode(GeminiErrorEnvelope.self, from: data)
        let message = parsed?.error.message ?? HTTPURLResponse.localizedString(forStatusCode: statusCode)
        let lower = message.lowercased()

        switch statusCode {
        case 400:
            if lower.contains("api key") || lower.contains("api_key_invalid") {
                return .invalidAPIKey(.gemini)
            }
            if lower.contains("model") && (lower.contains("not found") || lower.contains("unsupported")) {
                return .unsupportedModel(.gemini, modelID: modelID)
            }
            return .serverError(.gemini, statusCode: statusCode, message: message)
        case 401, 403:
            return .invalidAPIKey(.gemini)
        case 404:
            return .unsupportedModel(.gemini, modelID: modelID)
        case 429:
            if lower.contains("quota") || lower.contains("billing") {
                return .quotaExhausted(.gemini)
            }
            return .rateLimited(.gemini, retryAfterSeconds: nil)
        default:
            return .serverError(.gemini, statusCode: statusCode, message: message)
        }
    }
}

// MARK: - Gemini Codable Wire Models

private struct GeminiGenerateRequest: Encodable {
    let systemInstruction: GeminiContent?
    let contents: [GeminiContent]
    let generationConfig: GeminiGenerationConfig

    enum CodingKeys: String, CodingKey {
        case systemInstruction = "system_instruction"
        case contents
        case generationConfig
    }
}

private struct GeminiContent: Codable {
    let role: String?
    let parts: [GeminiPart]?
}

private struct GeminiPart: Codable {
    let text: String?
    /// Set by thinking models on internal "thought summary" parts, which must not be shown.
    var thought: Bool? = nil
}

private struct GeminiGenerationConfig: Encodable {
    let temperature: Double
    let maxOutputTokens: Int
}

private struct GeminiGenerateResponse: Decodable {
    let candidates: [GeminiCandidate]?
    let promptFeedback: GeminiPromptFeedback?
}

private struct GeminiCandidate: Decodable {
    let content: GeminiContent?
    let finishReason: String?
}

private struct GeminiPromptFeedback: Decodable {
    let blockReason: String?
}

private struct GeminiErrorEnvelope: Decodable {
    let error: GeminiErrorDetail
}

private struct GeminiErrorDetail: Decodable {
    let code: Int?
    let message: String?
    let status: String?
}
