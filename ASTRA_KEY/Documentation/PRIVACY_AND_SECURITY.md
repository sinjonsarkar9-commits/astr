# ASTRA KEY — Privacy & Security Policy

## Core Privacy Guarantees

1. **Zero Keystroke Logging**: ASTRA KEY never stores, caches, or uploads raw keystrokes.
2. **Explicit User-Triggered AI Only**: Text is sent to Google Gemini or Groq *only* when you explicitly tap an AI action button (`TikTok Slang`, `Grammar Correct`, `Normal Translate`, or `Hard Translate`).
3. **Preview Before Apply**: AI results are always displayed in a preview bar with **Apply**, **Retry**, and **Cancel** buttons. ASTRA KEY never silently replaces your text.
4. **Secure Field Blocking**: `SensitiveFieldGuard` inspects `UITextInputTraits` (`isSecureTextEntry`, `.password`, `.newPassword`, `.oneTimeCode`, `.creditCardNumber`, etc.) and automatically pauses AI features in sensitive fields.
5. **No Unauthorized Text Access**: ASTRA KEY uses only Apple's official `UITextDocumentProxy` API.
6. **Offline Support**: Standard typing works 100% offline. You can also toggle **Offline Typing Only** in Settings to block all outbound AI requests.
7. **Opt-In Local History**: AI history is **disabled by default**. If enabled, items are stored locally in your device's App Group container and can be deleted with one tap in **Settings → Privacy & Data**.

## Client-Side API Key Security Disclosure

- Gemini and Groq API keys are stored in the **iOS Keychain** (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`) and are **never hardcoded**, **never committed to Git**, and **never written to logs**.
- **Important Security Reality**: Any personal API key stored inside a client-side mobile application cannot be guaranteed 100% resistant to extraction if the device is jailbroken, compromised, or inspected with runtime instrumentation.
- **Recommended Best Practices**:
  - Set strict monthly spending caps and rate limits in [Google AI Studio](https://aistudio.google.com/apikey) and [Groq Console](https://console.groq.com/keys).
  - Rotate or revoke keys immediately if your device is lost or compromised.
  - Keep Apple signing certificates, `.p12` files, and provisioning profiles out of GitHub repositories.
