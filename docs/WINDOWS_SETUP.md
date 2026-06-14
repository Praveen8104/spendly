# Continuing Spendly on Windows (after switching from Linux)

This is what to install on a fresh Windows machine to keep building and shipping
Spendly. Versions below match what the app was built with on Linux — match them
to avoid surprises.

---

## ⚠️ 0. BEFORE you wipe Linux — back up the project folder
Copy the **entire `Apps/` folder** (all 3 projects, but `Spendly_V2/` is the one
that matters) to an **external drive or cloud**. It contains files that are
**gitignored and exist nowhere else**:

- `Spendly_V2/android/app/spendly-release.keystore`  ← the signing key
- `Spendly_V2/android/key.properties`  (passwords: `spendly2026`)
- `Spendly_V2/android/app/google-services.json`  (Firebase)

**If you lose the keystore you can NEVER update existing installs again.** A
`git clone` on Windows will NOT bring these back — only a real folder copy does.
Verify the backup opens and contains `spendly-release.keystore` before wiping.

After installing Windows, copy `Apps/` back to e.g. `C:\Users\<you>\Apps\`.

---

## 1. Versions used on Linux (target these on Windows)
| Tool | Version |
|---|---|
| Flutter | 3.44.2 (stable) — Dart 3.12.2 bundled |
| JDK | 17 (any 17.x; Android Studio's bundled JDK is fine) |
| Android SDK Platform | android-36 (also had 34, 35) |
| Android build-tools | 37.0.0 (also 34/36 present) |
| Android NDK | 28.2.13676358 |
| Gradle | 9.1.0 (auto-downloaded by the wrapper) |
| Android Gradle Plugin | 9.0.1 (auto-resolved) |
| Kotlin Gradle Plugin | 2.3.20 (auto-resolved) |
| google-services plugin | 4.4.2 (auto-resolved) |
| GitHub CLI (gh) | 2.62.0 |
| Git | any recent |
| Python + Pillow | only if regenerating the app icon |

Gradle/AGP/Kotlin/google-services are downloaded automatically by the build —
you only install Flutter + Android SDK + JDK + Git.

---

## 2. Install steps on Windows

### 2.1 Enable Developer Mode
Settings → Privacy & security → For developers → **Developer Mode = On**
(Flutter needs it for symlink support).

### 2.2 Git for Windows
Install from <https://git-scm.com/download/win>.

### 2.3 Flutter SDK
1. Download Flutter **3.44.2** (stable) Windows zip from
   <https://docs.flutter.dev/release/archive> (or `git clone` the stable branch).
2. Extract to a path **without spaces/special chars**, e.g. `C:\src\flutter`.
3. Add `C:\src\flutter\bin` to your **PATH** (Settings → search "environment
   variables" → Edit the user `Path` → New → that folder).
4. New terminal → `flutter --version` should show 3.44.2.

### 2.4 Android Studio (easiest way to get the SDK + drivers)
1. Install Android Studio from <https://developer.android.com/studio>.
2. First-run wizard installs the Android SDK, platform-tools, and an emulator.
3. Open **SDK Manager** (More Actions → SDK Manager):
   - **SDK Platforms** tab: install **Android 36** (API 36). (34/35 optional.)
   - **SDK Tools** tab (check "Show Package Details"): install
     - Android SDK Build-Tools **37.0.0**
     - NDK (Side by side) **28.2.13676358**
     - Android SDK Command-line Tools (latest)
     - Android SDK Platform-Tools (adb)
     - Google USB Driver
4. The SDK installs to `C:\Users\<you>\AppData\Local\Android\Sdk` by default.

### 2.5 JDK 17
Android Studio bundles a JDK (JetBrains Runtime 17) — simplest to use it. Point
Flutter at it if needed:
```
flutter config --jdk-dir "C:\Program Files\Android\Android Studio\jbr"
```
(Adjust the path to your Android Studio install.) Or install a standalone JDK 17
(e.g. Temurin) and set `JAVA_HOME`.

### 2.6 Environment variables
Add these (Settings → environment variables, user scope):
- `ANDROID_HOME = C:\Users\<you>\AppData\Local\Android\Sdk`
- Add to `Path`: `%ANDROID_HOME%\platform-tools` and `C:\src\flutter\bin`

### 2.7 Accept licenses + verify
```
flutter doctor --android-licenses     # press y to all
flutter doctor                         # Flutter ✓ and Android toolchain ✓
```
Chrome/Visual Studio (desktop) entries can stay red — this is Android-only.

### 2.8 GitHub CLI (for publishing updates)
Install from <https://cli.github.com/> (or `winget install GitHub.cli`), then:
```
gh auth login          # choose GitHub.com → HTTPS → login via browser
```
Repo for releases: `Praveen8104/spendly-releases`.

### 2.9 (Optional) Python + Pillow — only to regenerate the app icon
Install Python from python.org, then `pip install pillow`. NOTE: `tool/gen_icon.py`
uses a Linux font path; on Windows change the `FONT` constant to a Windows font,
e.g. `C:\Windows\Fonts\arialbd.ttf`. You usually don't need this — the generated
icon PNGs are already committed.

---

## 3. The phone (Realme RMX3371)
1. On the phone: Settings → About → tap "Version/Build number" 7× to unlock
   Developer options → enable **USB debugging**.
2. On Windows, install the **Realme/Oppo USB driver** (or the Google USB Driver
   from SDK Manager) so `adb` detects the device.
3. Plug in, accept the "Allow USB debugging" prompt, then:
   ```
   flutter devices        # should list RMX3371
   ```

---

## 4. First build on Windows
```
cd C:\Users\<you>\Apps\Spendly_V2
flutter pub get
dart run build_runner build            # regenerate Isar code if needed
flutter analyze lib test
flutter test
flutter build apk --release --no-tree-shake-icons --target-platform android-arm64
```
The first build is slow (downloads Gradle 9.1, AGP, deps); later builds are fast.

> Everything else — releasing/updating to friends, Firebase, the feature map —
> is in `docs/HANDOFF.md` and `docs/RELEASING.md`. The signing key, Firebase
> config, and gradle signing all work identically on Windows (paths in
> `key.properties` are relative).

---

## 5. Sanity checklist after the switch
- [ ] `spendly-release.keystore` + `key.properties` + `google-services.json` are
      present under `android/`.
- [ ] `flutter doctor` is green for Flutter + Android.
- [ ] `flutter build apk --release ...` produces a signed APK whose SHA-1 is
      `D9:D9:CD:F1:...:EA` (same key as before — run
      `apksigner verify --print-certs` from build-tools).
- [ ] `gh auth status` shows you logged in (for publishing).
- [ ] App installs + signs in (Firebase) on the phone.
