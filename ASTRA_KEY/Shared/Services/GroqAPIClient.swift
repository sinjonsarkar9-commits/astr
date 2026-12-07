import Foundation

/// Native URLSession client for the official Groq OpenAI-compatible Chat Completions API.
/// Endpoint: POST https://api.groq.com/openai/v1/chat/completions
/// Authentication: Authorization: Bearer <GROQ_API_KEY>
public final class GroqAPIClient: AIProviderProtocol, @unchecked Sendable {
    public let providerType: AIProviderType = .groq

    private let session: URLSession
    private let baseURL: String

    public init(
        session: URLSession = .shared,
        baseURL: String = "https://api.groq.com/openai/v1"
    ) {
        self.session = session
        self.baseURL = baseURL
    }

    public func generate(request: AIRequest, apiKey: String, timeoutSeconds: Double) async throws -> AIResponse {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw AIError.missingAPIKey(.groq)
        }

        guard let url = URL(string: "\(baseURL)/chat/completions") else {
            throw AIError.invalidResponse(.groq, detail: "Invalid endpoint URL.")
        }

        var urlRequest = URLRequest(url: url, timeoutInterval: timeoutSeconds)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")

        urlRequest.httpBody = try JSONEncoder().encode(Self.makePayload(for: request))

        let startTime = Date()
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch let urlError as URLError {
            if urlError.code == .timedOut {
                throw AIError.timeout(.groq)
            }
            if urlError.code == .notConnectedToInternet || urlError.code == .networkConnectionLost {
                throw AIError.noInternetConnection
            }
            throw AIError.networkFailure(urlError.localizedDescription)
        } catch {
            throw AIError.networkFailure(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIError.invalidResponse(.groq, detail: "Non-HTTP response received.")
        }

        if !(200...299).contains(httpResponse.statusCode) {
            let retryAfter = httpResponse.value(forHTTPHeaderField: "Retry-After").flatMap(Int.init)
            throw mapHTTPError(statusCode: httpResponse.statusCode, data: data, modelID: request.modelID, retryAfter: retryAfter)
        }

        let decoded: GroqChatResponse
        do {
            decoded = try JSONDecoder().decode(GroqChatResponse.self, from: data)
        } catch {
            throw AIError.invalidResponse(.groq, detail: "Failed to parse JSON response.")
        }

        let choice = decoded.choices.first
        let cleaned = PromptEngine.sanitizeModelOutput(choice?.message.content ?? "")
        guard !cleaned.isEmpty else {
            if choice?.finishReason == "length" {
                throw AIError.invalidResponse(.groq, detail: "The model ran out of output tokens. Try a shorter text.")
            }
            throw AIError.invalidResponse(.groq, detail: "Model returned an empty completion.")
        }
        let latencyMs = Int(Date().timeIntervalSince(startTime) * 1000)

        return AIResponse(
            outputText: cleaned,
            provider: .groq,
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
            // Reasoning models spend tokens thinking before they answer; a tiny budget
            // (previously 16) made the test fail with an empty completion.
            maxOutputTokens: 1024
        )
        let result = try await generate(request: pingRequest, apiKey: apiKey, timeoutSeconds: timeoutSeconds)
        return "Connected to \(result.modelID) (\(result.latencyMs) ms)"
    }

    /// Builds the wire request. Reasoning settings are model specific: Groq rejects
    /// parameters a model does not support, so they are only sent where they apply.
    static func makePayload(for request: AIRequest) -> GroqChatRequest {
        let model = request.modelID.lowercased()
        var reasoningEffort: String?
        var includeReasoning: Bool?
        var reasoningFormat: String?

        if model.hasPrefix("openai/gpt-oss") {
            // GPT-OSS reasons at "medium" by default, which is slow and can use up the whole
            // token budget on a short rewrite. "low" is plenty for translation and grammar.
            reasoningEffort = "low"
            includeReasoning = false
        } else if model.hasPrefix("qwen/") {
            // Qwen 3.x thinks by default; switch it off and keep any reasoning out of the reply.
            reasoningEffort = "none"
            reasoningFormat = "hidden"
        }

        return GroqChatRequest(
            model: request.modelID,
            messages: [
                GroqMessage(role: "system", content: request.systemPrompt),
                GroqMessage(role: "user", content: request.userPrompt)
            ],
            temperature: request.temperature,
            maxCompletionTokens: request.maxOutputTokens,
            reasoningEffort: reasoningEffort,
            includeReasoning: includeReasoning,
            reasoningFormat: reasoningFormat
        )
    }

    private func mapHTTPError(statusCode: Int, data: Data, modelID: String, retryAfter: Int?) -> AIError {
        let parsed = try? JSONDecoder().decode(GroqErrorEnvelope.self, from: data)
        let message = parsed?.error.message ?? HTTPURLResponse.localizedString(forStatusCode: statusCode)
        let code = parsed?.error.code?.lowercased() ?? ""
        let lower = message.lowercased()

        switch statusCode {
        case 401, 403:
            return .invalidAPIKey(.groq)
        case 404:
            return .unsupportedModel(.groq, modelID: modelID)
        case 400:
            if code.contains("model_not_found") || code.contains("model_decommissioned")
                || lower.contains("decommissioned") || lower.contains("does not exist") {
                return .unsupportedModel(.groq, modelID: modelID)
            }
            return .serverError(.groq, statusCode: statusCode, message: message)
        case 429:
            if lower.contains("quota") || lower.contains("credits") {
                return .quotaExhausted(.groq)
            }
            return .rateLimited(.groq, retryAfterSeconds: retryAfter)
        default:
            return .serverError(.groq, statusCode: statusCode, message: message)
        }
    }
}

// MARK: - Groq Codable Wire Models

/// Optional fields that are nil are left out of the JSON entirely.
struct GroqChatRequest: Encodable {
    let model: String
    let messages: [GroqMessage]
    let temperature: Double
    /// `max_tokens` is deprecated on Groq in favour of `max_completion_tokens`.
    let maxCompletionTokens: Int
    let reasoningEffort: String?
    let includeReasoning: Bool?
    let reasoningFormat: String?

    enum CodingKeys: String, CodingKey {
        case model
        case messages
        case temperature
        case maxCompletionTokens = "max_completion_tokens"
        case reasoningEffort = "reasoning_effort"
        case includeReasoning = "include_reasoning"
        case reasoningFormat = "reasoning_format"
    }
}

struct GroqMessage: Codable {
    let role: String
    let content: String
}

private struct GroqChatResponse: Decodable {
    let choices: [GroqChoice]
}

private struct GroqChoice: Decodable {
    let message: GroqResponseMessage
    let finishReason: String?

    enum CodingKeys: String, CodingKey {
        case message
        case finishReason = "finish_reason"
    }
}

/// Response messages may carry `content: null` (e.g. reasoning models that ran out of tokens),
/// so content is optional here instead of failing the whole JSON decode.
private struct GroqResponseMessage: Decodable {
    let role: String?
    let content: String?
}

private struct GroqErrorEnvelope: Decodable {
    let error: GroqErrorDetail
}

private struct GroqErrorDetail: Decodable {
    let message: String?
    let type: String?
    let code: String?
}
