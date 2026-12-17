# QCI Lens Android — 0.1.0 experimental preview

Android 8+ (API 26), Java 17, Android SDK 35, Gradle 8.9 / AGP 8.7.3. The public API shows active network transport and default data SIM radio type where allowed. It does not expose a universal live QCI/5QI query. Optional explicit root diagnostics run read-only fixed dumpsys commands on already-rooted devices; they may return no fields or historical/candidate values. No modem-specific backend, no root installation or permission bypass. QCI and 5QI are parsed separately, never inferred from speed.

Manual import and local structured history are available. Raw logs are not persisted or automatically uploaded; the app has no INTERNET permission. Root output is limited to 1 MiB and a 15-second process deadline; no automatic root polling. No device compatibility claims until actual tests.

Build with JDK 17, Android SDK 35 and Gradle 8.9: cd android; gradle :app:assembleDebug. GitHub Actions builds a debug-signed APK on Linux. Download the ZIP artifact and extract the APK; debug builds are for testing, not a stable production-signing key. Do not weaken Android security settings or install from untrusted sources.

Run the standalone parser check with javac and java as documented in .github/workflows/build-apk.yml. The Android module is independent from the iOS project. License: GPL-3.0-only.
