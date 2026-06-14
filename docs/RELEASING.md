# Releasing updates to your friends (no app store)

Spendly is distributed as a **signed APK** with an **in-app updater**: on launch
the app reads `version.json` from the **latest GitHub Release** and, if it
advertises a higher build number, shows a mandatory update that downloads and
installs the new APK.

Release repo: <https://github.com/Praveen8104/spendly-releases>

## One-time setup (already done — kept for reference)

### Release signing key is registered in Firebase  ⚠️ REQUIRED for sign-in
The app is signed with `android/app/spendly-release.keystore`. Its fingerprints
are registered in **Firebase console → Project settings → Your Android app**:

- **SHA-1:**  `D9:D9:CD:F1:18:18:06:43:AC:9A:1E:F6:7A:D3:C6:52:08:CC:A2:EA`
- **SHA-256:** `03:A1:D0:61:C1:B0:5D:B8:92:4D:3B:6F:BE:E7:AC:53:9D:C4:C3:BB:7A:BC:61:30:E9:72:B1:CE:8A:76:AF:22`

Without this, Google Sign-In fails on release builds.

### Protect the keystore  ⚠️ NEVER lose it
`android/app/spendly-release.keystore` + `android/key.properties`
(password `spendly2026`). Lose this key and you can **never update** existing
installs again. Back it up somewhere safe and private. It is gitignored.

## First install for a friend
Send them the APK once (e.g. the GitHub release's `spendly.apk`). They tap it to
install; Android asks them to **allow installing from this source** and may
prompt a **Play Protect scan** (normal for any app installed outside the Play
Store — tap "Install anyway"). From then on, all updates are the in-app prompt.

## Shipping an update (every time)
1. Bump the version in `pubspec.yaml` — **the `+N` build number must increase**:
   `version: 1.0.4+7`
2. Build the signed, **arm64-only** APK (≈26 MB vs ≈65 MB universal — much
   faster downloads; covers all modern phones):
   ```
   flutter build apk --release --no-tree-shake-icons --target-platform android-arm64
   cp build/app/outputs/flutter-apk/app-release.apk build/app/outputs/flutter-apk/spendly.apk
   ```
3. Write `build/app/outputs/flutter-apk/version.json`:
   ```json
   { "version": "1.0.4", "build": 7, "notes": "What's new…",
     "apkUrl": "https://github.com/Praveen8104/spendly-releases/releases/latest/download/spendly.apk" }
   ```
   The `build` must equal the new `+N`. The `apkUrl` never changes (the
   `latest/download` path always resolves to your newest release).
4. Publish a GitHub Release: repo → **Draft a new release** → tag `v1.0.4` →
   drag in **`spendly.apk`** + **`version.json`** → keep pre-release unchecked →
   **Publish**.
5. Done. Friends open Spendly → see **"Update required"** → it auto-downloads and
   installs.

The updater only prompts when `version.json`'s `build` is **higher** than the
installed build, so older releases can stay published.
