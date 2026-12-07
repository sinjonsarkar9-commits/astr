import SwiftUI
import UIKit

/// In-app TextDocumentProxy implementation so users can test the real ASTRA KEY keyboard UI
/// and live Gemini/Groq AI actions directly inside the companion app.
final class PreviewTextDocumentProxy: ObservableObject, TextDocumentProxyProtocol {
    @Published var text: String = ""
    var isSecureTextEntry: Bool = false
    var textContentType: UITextContentType? = nil
    var keyboardType: UIKeyboardType = .default
    var returnKeyType: UIReturnKeyType = .default

    var documentContextBeforeInput: String? { text }
    var documentContextAfterInput: String? { "" }
    var selectedText: String? { nil }

    func insertText(_ newText: String) {
        text.append(newText)
    }

    func deleteBackward() {
        guard !text.isEmpty else { return }
        text.removeLast()
    }

    func adjustTextPosition(byCharacterOffset offset: Int) {
        // Cursor preview handled at end of buffer in playground.
    }
}

struct KeyboardPreviewView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var previewProxy = PreviewTextDocumentProxy()
    @StateObject private var keyboardVM = KeyboardViewModel(hasFullAccess: true, needsInputModeSwitchKey: false)

    private let samplePrompts: [(label: String, mode: KeyboardMode, text: String)] = [
        ("English Slang", .english, "I am honestly very tired today and do not want to go outside."),
        ("Grammar Fix", .english, "me and him was going to the store yesterday but it close early"),
        ("Banglish → EN", .banglish, "Ami ajke onek tired, baire jete iccha kortese na."),
        ("বাংলা → EN", .banglish, "আমি আজকে অনেক ক্লান্ত, তাই বাইরে যেতে চাই না।"),
        ("Mixed → EN", .banglish, "Kal exam ache, tai ajke ar hang out korte parbo na bro.")
    ]

    var body: some View {
        let palette = appState.palette

        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Interactive Sandbox")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(palette.secondaryText)
                            Spacer()
                            Button("Clear") {
                                previewProxy.text = ""
                                keyboardVM.clearBanglishBuffer()
                                keyboardVM.cancelAIResult()
                                keyboardVM.refreshContext()
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(palette.accentPrimary)
                        }

                        // Live Text Output Canvas
                        VStack(alignment: .leading, spacing: 6) {
                            Text(previewProxy.text.isEmpty ? "Tap keys below or choose a sample to test typing & AI..." : previewProxy.text)
                                .font(.system(size: 17))
                                .foregroundColor(previewProxy.text.isEmpty ? palette.secondaryText : palette.primaryText)
                                .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
                        }
                        .astraCard(palette: palette)

                        // Sample Quick-Fill Chips
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Quick Test Samples")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(palette.secondaryText)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(samplePrompts, id: \.label) { sample in
                                        Button {
                                            keyboardVM.selectMode(sample.mode)
                                            if sample.mode == .banglish {
                                                // Staged in the BN-AI composer; tap Normal or Hard Translate.
                                                keyboardVM.clearBanglishBuffer()
                                                keyboardVM.banglishBuffer = sample.text
                                            } else {
                                                previewProxy.text = sample.text
                                                keyboardVM.refreshContext()
                                            }
                                        } label: {
                                            Text(sample.label)
                                                .font(.system(size: 12.5, weight: .semibold))
                                                .foregroundColor(palette.primaryText)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 7)
                                                .background(palette.keySurface)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                }

                Divider().overlay(palette.keyBorder)

                // Genuine ASTRA KEY SwiftUI Keyboard Surface
                KeyboardRootView(viewModel: keyboardVM)
            }
            .background(palette.canvasBackground.ignoresSafeArea())
            .navigationTitle("Keyboard Preview")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                keyboardVM.attachProxy(previewProxy)
                keyboardVM.reloadSettings()
            }
            .onChange(of: appState.settings) { _, _ in
                keyboardVM.reloadSettings()
            }
        }
    }
}
