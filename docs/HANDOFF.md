# Spendly — Handoff & How-To

Everything you need to continue Spendly on another machine (with or without
Claude). Read `CLAUDE.md` (root) and `docs/claude-memory/spendly-v2-project.md`
for the deep technical history; this file is the practical guide.

---

## 1. What Spendly is
A Flutter (Android-first) **expense tracker + bill-splitter** with UPI payments,
glassmorphic dark UI, offline-first local storage (Isar), and **optional
Firebase cloud sync**. It's distributed to friends **without an app store** via a
signed APK and an **in-app updater** (checks GitHub Releases on launch).

---

## 2. Moving to a new laptop

### 2a. Copy the whole `Spendly_V2/` folder
Copy the **entire** project folder. It contains files that are gitignored but
**must come along** (they're not in git):
- `android/app/spendly-release.keystore` — the release signing key
- `android/key.properties` — keystore passwords (store/key password: `spendly2026`)
- `android/app/google-services.json` — Firebase Android config
> ⚠️ Without the keystore you can never ship updates to existing installs. Keep
> a private backup of it somewhere safe in addition to the project copy.

### 2b. Install the toolchain on the new laptop
- **Flutter SDK 3.44.2 / Dart 3.12.2** (or compatible 3.x), on PATH.
- **Android SDK** (`ANDROID_HOME`), Java 17, licenses accepted, build-tools.
- Verify: `flutter doctor` should show Flutter ✓ + Android toolchain ✓.
- First time in the project: `flutter pub get`.
- Enable USB debugging on the phone; `flutter devices` should list it.

### 2c. Tools used for releasing (install once)
- **GitHub CLI** (`gh`) to publish releases:
  `gh auth login` (web flow) → authorize. Repo: `Praveen8104/spendly-releases`.
- (Optional) Python + Pillow only if regenerating the app icon (`tool/gen_icon.py`).

### 2d. Continuing with Claude on the new laptop
Claude Code auto-reads **`CLAUDE.md`** at the project root, which points to the
full memory in `docs/claude-memory/`. Just open the project and Claude has the
context. If you want, tell it: "read docs/claude-memory/spendly-v2-project.md".

---

## 3. Everyday commands

```bash
# Get packages
flutter pub get

# Regenerate Isar code after editing @collection models
dart run build_runner build

# Analyze + test
flutter analyze lib test
flutter test

# Run on the connected phone (debug)
flutter run -d <device-id>

# Build a signed RELEASE apk (arm64-only, ~25 MB) — always use these flags
flutter build apk --release --no-tree-shake-icons --target-platform android-arm64
# Output: build/app/outputs/flutter-apk/app-release.apk

# Install on the connected phone
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

> Release builds **must** include `--no-tree-shake-icons` (dynamic category
> icons) and should be `--target-platform android-arm64` (smaller download; all
> modern phones are arm64).

---

## 4. Shipping an update to your friends

The app checks `https://github.com/Praveen8104/spendly-releases/releases/latest/download/version.json`
on launch. If its `build` number is higher than the installed one, it shows a
**mandatory** "Update required" sheet that auto-downloads and installs the APK.

**Steps (each release):**
1. Bump the version in `pubspec.yaml` — **the `+N` build number MUST increase**:
   `version: 1.0.7+10`
2. Build + name the APK:
   ```bash
   flutter build apk --release --no-tree-shake-icons --target-platform android-arm64
   cp build/app/outputs/flutter-apk/app-release.apk build/app/outputs/flutter-apk/spendly.apk
   ```
3. Create `build/app/outputs/flutter-apk/version.json`:
   ```json
   { "version": "1.0.7", "build": 10, "notes": "What changed…",
     "apkUrl": "https://github.com/Praveen8104/spendly-releases/releases/latest/download/spendly.apk" }
   ```
   `build` must equal the new `+N`. `apkUrl` never changes.
4. Publish the GitHub release (assets must be named `spendly.apk` + `version.json`):
   ```bash
   gh release create v1.0.7 \
     build/app/outputs/flutter-apk/spendly.apk \
     build/app/outputs/flutter-apk/version.json \
     --repo Praveen8104/spendly-releases --title "1.0.7"
   ```
   (Or do it in the browser: repo → Draft a new release → drag both files.)
5. Done. Friends get prompted on next launch.

**Version naming:** the `1.0.x` part is cosmetic (shown in Settings); the `+N`
build number is what triggers updates. Keep them moving up together.

**First install for a new friend:** send them `spendly.apk`; they tap it,
allow "install from this source", and accept the Play Protect scan ("Install
anyway" — normal for any sideloaded app, signing doesn't remove it). Future
updates are the in-app prompt.

---

## 5. Cloud sync (Firebase) — already configured
Project `spendly-b718e`. Google Sign-In + Firestore are enabled; the release
key's SHA-1/256 are registered; Firestore rules restrict each user to
`users/{uid}/**`. See `docs/SETUP_FIREBASE.md` to re-create from scratch.
- If sign-in ever fails with `DEVELOPER_ERROR` → `PERMISSION_DENIED` after a
  signing change: register the new SHA-1/256 in Firebase, re-download
  `google-services.json`, and re-publish the Firestore rules.

---

## 6. What's been built (feature summary)
- **Dashboard:** net balance, income/expense/savings, savings-goal, spending-by-
  category donut, owed/you-owe (taps to Split tab), recent activity, your UPI QR.
  Each of the optional cards can be toggled in Settings → Home Screen.
- **Add Transaction:** amount/type/category, date+time, notes; **friends split**
  drawer (equal/custom, "they owe me / I owe them"), pick **multiple** contacts
  at once (one-time participants or saved friends).
- **Split tab (Friends):** balances, smart sort, settle up, **Make Payment**
  (opens UPI apps when you owe), **Request Payment** + your QR (when owed),
  multi-add friends from contacts, "Others" section for one-time participants.
- **Goals, Insights** (donut + weekly bars + budget thresholds), **History**
  (search, type filter, sort).
- **Settings:** profile (Google name/photo when signed in), **Cloud Sync**
  (sign in, Sync now, sign out, delete cloud data & sign out, last-synced time),
  UPI IDs (add/edit/default), appearance (theme + accent), home-screen toggles,
  manage categories, budget & savings, rollover preference (off by default),
  **Backup & Restore** (export JSON/Excel, import JSON or Excel).
- **Onboarding:** intro slides → sign-in → name (required); themed.
- **Cloud sync:** transactions, categories, friends, goals, settings — all sync
  (LWW for timestamped entities; data-preserving field merge for settings).
- **Updater:** mandatory, background download, arm64 (~25 MB).
- **Quality:** consistent themed toasts, designed empty states, paise-precise
  money + exact splits, UUID ids, unit tests, memoized state.

---

## 7. Key files map
- `lib/core/sync/` — cloud sync engine, settings merge, LWW, Firebase bootstrap, config
- `lib/core/update/` — in-app updater (config + service)
- `lib/data/backup/` — JSON + Excel backup codecs
- `lib/data/datasources/remote/` — Firebase remote + auth
- `lib/presentation/state/` — `SpendlyCubit` + `SpendlyState`
- `tool/gen_icon.py` — regenerates the gold ₹-coin launcher icon
- `android/key.properties`, `android/app/spendly-release.keystore` — signing
- `docs/` — this guide, releasing, firebase setup, and the Claude memory copy
