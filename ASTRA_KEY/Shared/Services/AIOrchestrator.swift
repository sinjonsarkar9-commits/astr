import Foundation

/// Coordinates AI execution across Gemini & Groq with routing, fallback, offline protection,
/// secure-field enforcement, and optional user-approved local history logging.
public final class AIOrchestrator: @unchecked Sendable {
    private let geminiClient: AIProviderProtocol
    private let groqClient: AIProviderProtocol
    private let keychain: KeychainStoring
    private let storage: AppGroupStorage
    private let promptEngine: PromptEngine

    public init(
        geminiClient: AIProviderProtocol = GeminiAPIClient(),
        groqClient: AIProviderProtocol = GroqAPIClient(),
        keychain: KeychainStoring = KeychainService.shared,
        storage: AppGroupStorage = .shared,
        promptEngine: PromptEngine = PromptEngine()
    ) {
        self.geminiClient = geminiClient
        self.groqClient = groqClient
        self.keychain = keychain
        self.storage = storage
        self.promptEngine = promptEngine
    }

    public func process(
        text: String,
        action: AIAction,
        settings: AppSettings,
        isSecureField: Bool = false,
        hasFullAccess: Bool = true,
        isNetworkAvailable: Bool = true,
        overrideProvider: AIProviderType? = nil
    ) async throws -> AIResponse {
        guard !isSecureField else {
            throw AIError.secureFieldBlocked
        }
        guard hasFullAccess else {
            throw AIError.fullAccessRequired
        }
        guard !settings.offlineModeOnly else {
            throw AIError.offlineModeEnabled
        }
        guard isNetworkAvailable else {
            throw AIError.noInternetConnection
        }

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw AIError.emptyInput
        }

        let orderedProviders = resolveProviderOrder(settings: settings, overrideProvider: overrideProvider)
        guard !orderedProviders.isEmpty else {
            throw AIError.noEnabledProvider
        }

        var lastError: AIError?

        for (index, provider) in orderedProviders.enumerated() {
            // Stop immediately if the user cancelled or switched modes; never fall back
            // to the secondary provider for a request nobody is waiting for.
            try Task.checkCancellation()
            do {
                guard settings.isProviderEnabled(provider) else {
                    throw AIError.providerDisabled(provider)
                }
                guard let apiKey = keychain.loadAPIKey(for: provider),
                      !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    throw AIError.missingAPIKey(provider)
                }

                let modelID = settings.modelID(for: provider)
                let request = promptEngine.createRequest(
                    inputText: trimmed,
                    action: action,
                    modelID: modelID
                )

                let client = client(for: provider)
                let response = try await client.generate(
                    request: request,
                    apiKey: apiKey,
                    timeoutSeconds: settings.requestTimeoutSeconds
                )

                let finalResponse = AIResponse(
                    outputText: response.outputText,
                    provider: response.provider,
                    modelID: response.modelID,
                    latencyMs: response.latencyMs,
                    usedFallback: index > 0
                )

                if settings.saveAIHistory {
                    let historyItem = AIHistoryItem(
                        action: action,
                        provider: finalResponse.provider,
                        modelID: finalResponse.modelID,
                        inputText: trimmed,
                        outputText: finalResponse.outputText
                    )
                    storage.appendHistoryItem(historyItem, maxItems: settings.maxHistoryCount)
                }

                return finalResponse
            } catch let aiError as AIError {
                if Task.isCancelled { throw CancellationError() }
                lastError = aiError
                if !aiError.isEligibleForFallback {
                    throw aiError
                }
                continue
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                if Task.isCancelled { throw CancellationError() }
                lastError = .networkFailure(error.localizedDescription)
                continue
            }
        }

        throw lastError ?? AIError.noEnabledProvider
    }

    public func testConnection(for provider: AIProviderType, apiKey: String, modelID: String, timeoutSeconds: Double = 15.0) async throws -> String {
        let client = client(for: provider)
        return try await client.testConnection(apiKey: apiKey, modelID: modelID, timeoutSeconds: timeoutSeconds)
    }

    public func resolveProviderOrder(settings: AppSettings, overrideProvider: AIProviderType? = nil) -> [AIProviderType] {
        if let overrideProvider {
            return [overrideProvider]
        }

        switch settings.routingMode {
        case .geminiOnly:
            return settings.geminiEnabled ? [.gemini] : []
        case .groqOnly:
            return settings.groqEnabled ? [.groq] : []
        case .manual:
            let selected = settings.manualSelectedProvider
            return settings.isProviderEnabled(selected) ? [selected] : []
        case .primaryWithFallback:
            var list: [AIProviderType] = []
            if settings.isProviderEnabled(settings.primaryProvider) {
                list.append(settings.primaryProvider)
            }
            if settings.enableSecondaryFallback {
                let secondary = settings.primaryProvider.alternate
                if settings.isProviderEnabled(secondary) {
                    list.append(secondary)
                }
            }
            return list
        }
    }

    private func client(for provider: AIProviderType) -> AIProviderProtocol {
        switch provider {
        case .gemini: return geminiClient
        case .groq: return groqClient
        }
    }
}
