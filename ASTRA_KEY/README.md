# ASTRA KEY — Native iOS AI Keyboard (Swift / SwiftUI / UIKit)

**ASTRA KEY** is a complete, native iOS 17+ system keyboard extension and companion app designed for **English** and **BN-AI (Bangla / Banglish → English AI translation)**, powered by **Google Gemini** and **Groq** APIs.

## Key Features

### Two Native Typing Modes
- **Mode A — English (QWERTY)**: Full QWERTY layout, Shift & Caps Lock, Numbers & Symbols (`123` / `#+=`), built-in Emoji picker, offline Suggestion Bar, double-space period, auto-capitalization, haptic feedback, Globe keyboard switching, and two prominent AI buttons:
  - **TikTok Slang**: Natural Gen Z / TikTok-style rewrite preserving meaning without forced slang.
  - **Grammar Correct**: Natural grammar, spelling, and punctuation fixes without robotic formality.
- **Mode B — BN-AI (Bangla / Banglish → English)**: QWERTY staging composer with a `123` number/symbol key (same corner as English), and two prominent AI buttons:
  - **Normal Translate**: Simple, natural B2-level English (e.g., `"Ami ajke onek tired, baire jete iccha kortese na."` → `"I'm very tired today, so I don't feel like going out."`).
  - **Hard Translate**: Advanced native-level English with idioms, phrasal verbs, and natural expressions (e.g., → `"I'm totally wiped out today, I just can't be bothered to head out."`).
  - The **Translate** key runs the highlighted mode, then becomes **Apply**. With an empty composer, the buttons translate the selected text or current line of the text field (including Bangla script).
  - Nothing is inserted without confirmation (**Apply / Retry / Cancel**).

### Dual AI Provider Engine (Gemini + Groq)
- Independent **Google Gemini** (`generativelanguage.googleapis.com/v1beta/models/{model}:generateContent` via `x-goog-api-key`) and **Groq** (`api.groq.com/openai/v1/chat/completions` via `Authorization: Bearer`) native `URLSession` clients using Swift Concurrency (`async/await`).
- Current official model presets (`gemini-3.5-flash-lite`, `gemini-3.8-flash`, `gemini-3.6-flash`, `gemini-4-hydrogen`, `gemini-4-argon`, `gemini-4-carbon`; `openai/gpt-oss-20b`, `openai/gpt-oss-120b`, `qwen/qwen3.8-27b`) plus custom model ID override.
- Routing modes: **Gemini Only**, **Groq Only**, **Manual Selection** (toggle directly from keyboard toolbar), and **Primary + Automatic Secondary Fallback**.
- Full error handling: invalid API key, rate limits (429), quota exhaustion, timeouts, unsupported models, network failures, offline mode, and missing Full Access.

### Privacy & Security First
- API keys stored in **iOS Keychain** (never hardcoded, never logged).
- Non-sensitive settings shared between Host App and Keyboard Extension via **App Groups** (`group.com.astrakey.shared`).
- Zero keystroke logging; AI runs only on explicit button tap and never replaces text without user confirmation (**Apply / Retry / Cancel**).
- Automatic AI lock in password, OTP, and payment fields (`SensitiveFieldGuard`).

## Repository Structure

```text
ASTRA_KEY/
├── project.yml                         # XcodeGen specification
├── .github/workflows/ios-build.yml     # GitHub Actions macOS Simulator build & test CI
├── ASTRA_KEY_App/                      # Native iOS Companion App (SwiftUI)
│   ├── App/
│   ├── Dashboard/                      # Dashboard + live Interactive Keyboard Preview
│   ├── DesignSystem/
│   ├── Onboarding/
│   ├── APISettings/                    # Gemini & Groq key/model/routing config
│   ├── LanguageSettings/               # Keyboard & Language settings
│   ├── ThemeSettings/                  # 4 dark-first graphite/violet/blue/OLED themes
│   └── Privacy/                        # Privacy controls, history deletion & About
├── ASTRA_KEY_Keyboard/                 # Genuine Apple Custom Keyboard Extension
│   ├── KeyboardViewController.swift    # UIInputViewController entry point
│   ├── KeyboardRootView.swift
│   ├── English/
│   ├── Banglish/                       # BN-AI translation keyboard
│   ├── AI/                             # AIToolbarView & AIResultPreviewBar
│   ├── Input/                          # KeyboardViewModel & DocumentProxyAdapter
│   └── Components/                     # KeyButtonView & EmojiPickerView
├── Shared/                             # Shared Models, Protocols, Services & Utilities
├── Tests/                              # XCTest unit tests
├── Assets/Assets.xcassets/             # AppIcon (1024x1024) & AccentColor
└── Documentation/                      # Architecture, Setup/Build, Privacy & Security
```

## Windows 11 + GitHub Actions Workflow

See [`Documentation/SETUP_AND_BUILD.md`](Documentation/SETUP_AND_BUILD.md) for complete GitHub push instructions, macOS runner CI compilation, and physical iPhone installation steps.

## Documentation
- [Architecture Overview](Documentation/ARCHITECTURE.md)
- [Setup & Build Guide (Windows + GitHub Actions + Xcode)](Documentation/SETUP_AND_BUILD.md)
- [Privacy & Security Policy](Documentation/PRIVACY_AND_SECURITY.md)
