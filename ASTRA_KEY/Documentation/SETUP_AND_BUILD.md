# ASTRA KEY — Setup, Windows Workflow & Build Guide

## Developing on Windows 11 (Without a Local Mac)

Windows cannot natively compile or code-sign iOS `.ipa` binaries. ASTRA KEY is structured so you can edit all Swift code on Windows 11 and automatically generate, compile, and test the Xcode project on **GitHub Actions macOS runners**.

### 1. Push Repository to GitHub
```bash
git init
git add .
git commit -m "Initial commit: ASTRA KEY native iOS AI keyboard"
git branch -M main
git remote add origin https://github.com/<YOUR_USERNAME>/ASTRA_KEY.git
git push -u origin main
```

### 2. Automated Cloud Compilation (GitHub Actions)
Every push to `main` triggers `.github/workflows/ios-build.yml` on `macos-15`:
1. Installs **XcodeGen** via Homebrew.
2. Generates `ASTRA_KEY.xcodeproj` from `project.yml`.
3. Validates schemes and targets (`xcodebuild -list`).
4. Compiles `ASTRA_KEY` (Host App) for iOS Simulator (`CODE_SIGNING_ALLOWED=NO`).
5. Compiles `ASTRA_KEY_Keyboard` (Keyboard Extension) for iOS Simulator.
6. Runs `ASTRA_KEY_Tests` on an available iPhone Simulator.
7. Uploads build logs and `TestResults.xcresult` as downloadable GitHub Actions artifacts.

### 3. Building & Installing on a Physical iPhone (Remote Mac / Mac-in-Cloud)
To install on a real iPhone:
1. Open the repo on macOS with Xcode 15.4+ and run `xcodegen generate`.
2. Open `ASTRA_KEY.xcodeproj` in Xcode.
3. Under **Signing & Capabilities** for BOTH `ASTRA_KEY` and `ASTRA_KEY_Keyboard`:
   - Select your Apple Developer Team.
   - Update Bundle Identifiers (`com.yourname.astrakey` and `com.yourname.astrakey.keyboard`) and matching App Group (`group.com.yourname.astrakey.shared`) if needed.
4. Connect your iPhone and run the `ASTRA_KEY` scheme.
5. On iPhone: **Settings → General → Keyboard → Keyboards → Add New Keyboard → ASTRA KEY**, then enable **Allow Full Access** to allow Gemini/Groq API calls.

### 4. Tests That Require a Physical iPhone
While all unit tests (typing logic, BN-AI translation flow, Bangla text replacement, settings migration, prompt generation, mocked Gemini/Groq APIs, fallback routing, offline mode, secure field guard, and App Group storage) run on iOS Simulator in GitHub Actions, the following require a real iPhone:
- Switching system keyboards via the Globe key inside third-party apps (WhatsApp, Messages, Safari).
- Verifying iOS **Allow Full Access** toggle behavior and real Keychain sharing between App and Extension with a signed provisioning profile.
- Feeling Taptic Engine haptic feedback.
- Testing live Gemini/Groq API latency on cellular/Wi-Fi networks.
