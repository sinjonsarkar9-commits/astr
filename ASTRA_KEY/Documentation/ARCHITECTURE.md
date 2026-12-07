# ASTRA KEY — Technical Architecture

ASTRA KEY is a native iOS 17+ application and Apple Custom Keyboard Extension written in **Swift 5.9**, **SwiftUI**, and **UIKit** using modular **MVVM / Clean Architecture** with zero third-party SDK dependencies.

## Target Structure

1. **`ASTRA_KEY` (Host Application Target)**
   - Onboarding, Dashboard, live Interactive Keyboard Preview, API Settings, Keyboard/Language/Theme Settings, Privacy, and About screens.
   - Shares non-sensitive preferences via App Groups (`group.com.astrakey.shared`) and API keys via iOS Keychain (`com.astrakey.ios.apikeys`).

2. **`ASTRA_KEY_Keyboard` (Custom Keyboard Extension Target)**
   - Genuine `UIInputViewController` (`KeyboardViewController.swift`) embedding `KeyboardRootView` via `UIHostingController`.
   - Uses `textDocumentProxy` wrapped behind `TextDocumentProxyProtocol` for testability and strict separation of concerns.
   - `APPLICATION_EXTENSION_API_ONLY = YES`; zero forbidden `UIApplication.shared` calls.

3. **`Shared/` (Shared Core Layer)**
   - **Models**: `KeyboardMode`, `AIProviderType`, `AIAction`, `AIModelCatalog`, `AIError`, `AstraThemePreset`, `AppSettings`.
   - **Protocols**: `AIProviderProtocol`, `KeychainStoring`, `TextDocumentProxyProtocol`.
   - **Services**: `GeminiAPIClient`, `GroqAPIClient`, `AIOrchestrator`, `PromptEngine`, `KeychainService`, `AppGroupStorage`, `NetworkMonitor`.
   - **Utilities**: `EnglishTextEngine`, `SensitiveFieldGuard`, `HapticEngine`.

4. **`ASTRA_KEY_Tests` (XCTest Suite)**
   - Deterministic unit tests using `MockURLProtocol`, `MockTextDocumentProxy`, and `InMemoryKeychainStore`.

## Official API Endpoints Used

- **Google Gemini REST API**: `POST https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent` with `x-goog-api-key` header.
- **Groq Chat Completions API**: `POST https://api.groq.com/openai/v1/chat/completions` with `Authorization: Bearer <key>` header.
