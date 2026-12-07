import Foundation
import SwiftUI

public enum ShiftState: Equatable {
    case lowercase
    case shifted
    case capsLock
}

/// Key layer for the QWERTY-based keyboards (English and BN-AI).
public enum EnglishLayer: Equatable {
    case letters
    case numbers
    case symbols
    case emoji
}

public enum AIExecutionState: Equatable {
    case idle
    case loading(AIAction)
    case preview(response: AIResponse, action: AIAction, originalText: String)
    case error(message: String, action: AIAction)
}

/// Core MVVM ViewModel driving the ASTRA KEY custom keyboard across the English and BN-AI modes.
@MainActor
public final class KeyboardViewModel: ObservableObject {
    @Published public var settings: AppSettings
    @Published public var activeMode: KeyboardMode
    @Published public var shiftState: ShiftState = .lowercase
    @Published public var englishLayer: EnglishLayer = .letters
    /// Letters / 123 / #+= layer of the BN-AI keyboard (mirrors the English 123 key).
    @Published public var banglishLayer: EnglishLayer = .letters
    @Published public var suggestions: [String] = []
    @Published public var aiState: AIExecutionState = .idle
    @Published public var editablePreviewText: String = ""
    /// Staging composer for BN-AI: Bangla / Banglish typed here is translated, not inserted.
    @Published public var banglishBuffer: String = ""
    /// The BN-AI translation style used by the Translate (return) key: the last one tapped.
    @Published public var preferredTranslateAction: AIAction = .normalTranslate
    @Published public var isSecureField: Bool = false
    @Published public var hasFullAccess: Bool = true
    @Published public var needsInputModeSwitchKey: Bool = true

    private weak var proxy: TextDocumentProxyProtocol?
    private let orchestrator: AIOrchestrator
    private let storage: AppGroupStorage
    private let englishEngine = EnglishTextEngine()
    private let networkMonitor: NetworkMonitor
    private var lastShiftTapTime: Date = .distantPast
    private var lastSpaceTapTime: Date = .distantPast
    private var pendingTargetContext: DocumentTextManipulator.TargetContext?
    private var activeAITask: Task<Void, Never>?
    /// Incremented for every AI request so a late result from an old request is ignored.
    private var aiRequestGeneration: Int = 0

    public var onAdvanceInputMode: (() -> Void)?

    public init(
        proxy: TextDocumentProxyProtocol? = nil,
        orchestrator: AIOrchestrator = AIOrchestrator(),
        storage: AppGroupStorage = .shared,
        networkMonitor: NetworkMonitor = .shared,
        hasFullAccess: Bool = true,
        needsInputModeSwitchKey: Bool = true
    ) {
        let loaded = storage.loadSettings()
        self.settings = loaded
        self.activeMode = loaded.enabledModes.contains(loaded.defaultMode)
            ? loaded.defaultMode
            : (loaded.enabledModes.first ?? .english)
        self.proxy = proxy
        self.orchestrator = orchestrator
        self.storage = storage
        self.networkMonitor = networkMonitor
        self.hasFullAccess = hasFullAccess
        self.needsInputModeSwitchKey = needsInputModeSwitchKey
        HapticEngine.shared.configure(strength: loaded.hapticStrength, enabled: loaded.hapticFeedbackEnabled)
        refreshContext()
    }

    public var palette: AstraThemePalette {
        AstraThemePalette.palette(for: settings.themePreset)
    }

    /// Modes shown in the toolbar switcher, always in a stable order.
    public var visibleModes: [KeyboardMode] {
        let modes = KeyboardMode.allCases.filter { settings.enabledModes.contains($0) }
        return modes.isEmpty ? KeyboardMode.allCases : modes
    }

    public var isAIBusy: Bool {
        if case .loading = aiState { return true }
        return false
    }

    public var hasAIPreview: Bool {
        if case .preview = aiState { return true }
        return false
    }

    public func attachProxy(_ proxy: TextDocumentProxyProtocol) {
        self.proxy = proxy
        refreshContext()
    }

    public func reloadSettings() {
        let loaded = storage.loadSettings()
        self.settings = loaded
        HapticEngine.shared.configure(strength: loaded.hapticStrength, enabled: loaded.hapticFeedbackEnabled)
        if !loaded.enabledModes.contains(activeMode), let first = loaded.enabledModes.first {
            selectMode(first)
        }
        if loaded.offlineModeOnly, isAIBusy {
            resetAIState()
        }
    }

    public func refreshContext() {
        guard let proxy else { return }
        isSecureField = SensitiveFieldGuard.isSensitive(proxy: proxy)
        if isSecureField {
            switch aiState {
            case .preview, .loading:
                resetAIState()
            default:
                break
            }
        }
        updateAutoCapitalization()
        updateSuggestions()
    }

    // MARK: - Mode Switching

    public func selectMode(_ mode: KeyboardMode) {
        guard activeMode != mode else { return }
        // Cancel any in-flight AI request so its result can't appear in the other mode.
        resetAIState()
        activeMode = mode
        englishLayer = .letters
        banglishLayer = .letters
        shiftState = .lowercase
        HapticEngine.shared.modeSwitch(enabled: settings.hapticFeedbackEnabled)
        updateAutoCapitalization()
        updateSuggestions()
    }

    public func switchToNextKeyboard() {
        HapticEngine.shared.specialKeyTap(enabled: settings.hapticFeedbackEnabled)
        onAdvanceInputMode?()
    }

    public func toggleManualProvider() {
        settings.manualSelectedProvider = settings.manualSelectedProvider.alternate
        // Merge into the latest stored settings so we don't overwrite changes made in the app.
        var stored = storage.loadSettings()
        stored.manualSelectedProvider = settings.manualSelectedProvider
        storage.saveSettings(stored)
        HapticEngine.shared.modeSwitch(enabled: settings.hapticFeedbackEnabled)
    }

    // MARK: - Character Input & Editing

    public func insertCharacter(_ rawChar: String) {
        HapticEngine.shared.keyTap(enabled: settings.hapticFeedbackEnabled)

        if activeMode == .banglish {
            let output = applyShiftIfNeeded(rawChar)
            banglishBuffer.append(output)
            if shiftState == .shifted {
                shiftState = .lowercase
            }
            invalidateStalePreview()
            return
        }

        let output = (englishLayer == .letters) ? applyShiftIfNeeded(rawChar) : rawChar
        proxy?.insertText(output)

        if shiftState == .shifted {
            shiftState = .lowercase
        }
        updateAutoCapitalization()
        updateSuggestions()
    }

    public func insertSpace() {
        HapticEngine.shared.keyTap(enabled: settings.hapticFeedbackEnabled)

        if activeMode == .banglish {
            banglishBuffer.append(" ")
            invalidateStalePreview()
            return
        }

        let now = Date()
        if settings.doubleSpacePeriodEnabled,
           now.timeIntervalSince(lastSpaceTapTime) < 0.35,
           englishEngine.shouldConvertDoubleSpaceToPeriod(contextBeforeInput: proxy?.documentContextBeforeInput) {
            proxy?.deleteBackward()
            proxy?.insertText(". ")
            lastSpaceTapTime = .distantPast
            updateAutoCapitalization()
            updateSuggestions()
            return
        }

        proxy?.insertText(" ")
        lastSpaceTapTime = now
        updateAutoCapitalization()
        updateSuggestions()
    }

    public func insertReturn() {
        HapticEngine.shared.specialKeyTap(enabled: settings.hapticFeedbackEnabled)

        if activeMode == .banglish {
            if hasAIPreview {
                // Second tap on Translate confirms the shown translation.
                applyAIResult()
            } else if isAIBusy {
                return
            } else if !banglishBuffer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                triggerAIAction(preferredTranslateAction)
            } else {
                proxy?.insertText("\n")
            }
            return
        }

        proxy?.insertText("\n")
        updateAutoCapitalization()
        updateSuggestions()
    }

    public func handleBackspace() {
        HapticEngine.shared.keyTap(enabled: settings.hapticFeedbackEnabled)

        if activeMode == .banglish {
            if !banglishBuffer.isEmpty {
                banglishBuffer.removeLast()
                invalidateStalePreview()
            } else {
                proxy?.deleteBackward()
            }
            return
        }

        proxy?.deleteBackward()
        updateAutoCapitalization()
        updateSuggestions()
    }

    public func handleShiftTap() {
        HapticEngine.shared.specialKeyTap(enabled: settings.hapticFeedbackEnabled)
        let now = Date()
        switch shiftState {
        case .lowercase:
            shiftState = .shifted
        case .shifted:
            if now.timeIntervalSince(lastShiftTapTime) < 0.35 {
                shiftState = .capsLock
            } else {
                shiftState = .lowercase
            }
        case .capsLock:
            shiftState = .lowercase
        }
        lastShiftTapTime = now
    }

    /// Toggles the 123 key on the BN-AI keyboard (letters <-> numbers).
    public func toggleBanglishNumbers() {
        HapticEngine.shared.specialKeyTap(enabled: settings.hapticFeedbackEnabled)
        banglishLayer = (banglishLayer == .letters) ? .numbers : .letters
    }

    public func applySuggestion(_ suggestion: String) {
        guard let proxy else { return }
        HapticEngine.shared.modeSwitch(enabled: settings.hapticFeedbackEnabled)
        let current = englishEngine.currentWord(in: proxy.documentContextBeforeInput)
        for _ in 0..<current.count {
            proxy.deleteBackward()
        }
        proxy.insertText(suggestion + " ")
        updateAutoCapitalization()
        updateSuggestions()
    }

    public func moveCursor(by offset: Int) {
        proxy?.adjustTextPosition(byCharacterOffset: offset)
        HapticEngine.shared.modeSwitch(enabled: settings.hapticFeedbackEnabled)
    }

    public func clearBanglishBuffer() {
        banglishBuffer = ""
        if hasAIPreview || isAIBusy {
            resetAIState()
        }
    }

    // MARK: - AI Actions (Always Preview & Confirm — Never Auto-Replace)

    public func triggerAIAction(_ action: AIAction) {
        resetAIState()
        HapticEngine.shared.specialKeyTap(enabled: settings.hapticFeedbackEnabled)

        if action.isTranslation {
            preferredTranslateAction = action
        }

        if isSecureField {
            aiState = .error(message: AIError.secureFieldBlocked.localizedDescription, action: action)
            HapticEngine.shared.aiError(enabled: settings.hapticFeedbackEnabled)
            return
        }

        let inputText: String
        let targetContext: DocumentTextManipulator.TargetContext?
        if action.isTranslation {
            let trimmedBuffer = banglishBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedBuffer.isEmpty {
                // Translate what was typed in the BN-AI composer.
                inputText = trimmedBuffer
                targetContext = nil
            } else if let proxy, let extracted = DocumentTextManipulator.extractTargetText(from: proxy) {
                // Composer empty: translate the selected text or the current line in the text field
                // (this is how Bangla-script text typed with another keyboard or pasted gets translated).
                inputText = extracted.text
                targetContext = extracted
            } else {
                aiState = .error(message: "Type Bangla or Banglish first, then tap Normal or Hard Translate.", action: action)
                HapticEngine.shared.aiError(enabled: settings.hapticFeedbackEnabled)
                return
            }
        } else {
            guard let proxy, let extracted = DocumentTextManipulator.extractTargetText(from: proxy) else {
                aiState = .error(message: AIError.emptyInput.localizedDescription, action: action)
                HapticEngine.shared.aiError(enabled: settings.hapticFeedbackEnabled)
                return
            }
            inputText = extracted.text
            targetContext = extracted
        }

        pendingTargetContext = targetContext
        aiState = .loading(action)

        let currentSettings = settings
        let fullAccess = hasFullAccess
        let secureField = isSecureField
        let networkAvailable = networkMonitor.isConnected
        let orchestrator = self.orchestrator
        aiRequestGeneration += 1
        let generation = aiRequestGeneration

        activeAITask = Task { [weak self] in
            do {
                let response = try await orchestrator.process(
                    text: inputText,
                    action: action,
                    settings: currentSettings,
                    isSecureField: secureField,
                    hasFullAccess: fullAccess,
                    isNetworkAvailable: networkAvailable
                )
                guard let self, !Task.isCancelled, generation == self.aiRequestGeneration else { return }
                self.editablePreviewText = response.outputText
                self.aiState = .preview(response: response, action: action, originalText: inputText)
                HapticEngine.shared.aiSuccess(enabled: self.settings.hapticFeedbackEnabled)
            } catch is CancellationError {
                return
            } catch {
                guard let self, !Task.isCancelled, generation == self.aiRequestGeneration else { return }
                self.aiState = .error(message: error.localizedDescription, action: action)
                HapticEngine.shared.aiError(enabled: self.settings.hapticFeedbackEnabled)
            }
        }
    }

    public func applyAIResult() {
        guard case .preview(_, let action, _) = aiState else { return }
        let finalOutput = editablePreviewText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !finalOutput.isEmpty, let proxy else {
            resetAIState()
            return
        }

        if action.isTranslation && pendingTargetContext == nil {
            // Translation of the composer text: insert it at the cursor, separated by a space
            // from any word directly before the cursor.
            let before = proxy.documentContextBeforeInput ?? ""
            let needsLeadingSpace = !(before.last.map { $0.isWhitespace } ?? true)
            proxy.insertText(needsLeadingSpace ? " " + finalOutput : finalOutput)
            banglishBuffer = ""
        } else {
            DocumentTextManipulator.applyReplacement(finalOutput, target: pendingTargetContext, to: proxy)
        }

        pendingTargetContext = nil
        editablePreviewText = ""
        aiState = .idle
        HapticEngine.shared.aiSuccess(enabled: settings.hapticFeedbackEnabled)
        updateAutoCapitalization()
        updateSuggestions()
    }

    public func cancelAIResult() {
        resetAIState()
        HapticEngine.shared.modeSwitch(enabled: settings.hapticFeedbackEnabled)
    }

    public func retryLastAIAction() {
        switch aiState {
        case .preview(_, let action, _):
            triggerAIAction(action)
        case .error(_, let action):
            triggerAIAction(action)
        default:
            break
        }
    }

    // MARK: - Private Helpers

    private func resetAIState() {
        activeAITask?.cancel()
        activeAITask = nil
        aiRequestGeneration += 1
        pendingTargetContext = nil
        editablePreviewText = ""
        aiState = .idle
    }

    /// Editing the composer after a translation was shown makes that translation stale.
    private func invalidateStalePreview() {
        switch aiState {
        case .preview, .error:
            resetAIState()
        default:
            break
        }
    }

    private func applyShiftIfNeeded(_ char: String) -> String {
        switch shiftState {
        case .lowercase: return char.lowercased()
        case .shifted, .capsLock: return char.uppercased()
        }
    }

    private func updateAutoCapitalization() {
        guard activeMode == .english, settings.autoCapitalizationEnabled, shiftState != .capsLock else { return }
        if englishEngine.shouldAutoCapitalize(contextBeforeInput: proxy?.documentContextBeforeInput) {
            shiftState = .shifted
        } else if shiftState == .shifted {
            shiftState = .lowercase
        }
    }

    private func updateSuggestions() {
        guard activeMode == .english, settings.showSuggestionBar else {
            suggestions = []
            return
        }
        suggestions = englishEngine.suggestions(for: proxy?.documentContextBeforeInput, limit: 3)
    }
}
