# Spendly — project guide for Claude

> **⚠️ READ THIS FIRST — this is a CONTINUATION of an existing, shipping app,
> not a new project.** It was built over a long prior Claude session on another
> machine (Linux), then moved here. Before doing anything, read these to restore
> full context:
> 1. **`docs/claude-memory/spendly-v2-project.md`** — the complete accumulated
>    project memory (architecture, every feature, decisions, gotchas). Most important.
> 2. **`docs/HANDOFF.md`** — what's built + how to build/release/update.
> 3. This file (rest of it) — quick orientation + conventions.
>
> The full prior conversation is in `conversation/transcript.md` (reference only —
> don't ingest it wholesale; the two files above are the efficient path).
> Then continue with whatever the user asks. Do NOT re-architect or "start fresh".

Spendly is a premium, glassmorphic-dark **expense tracker + bill-splitter (UPI)**
for Android, built in Flutter. Offline-first (Isar), with optional Firebase
cloud sync. Distributed to a small group of friends **outside the Play Store**
via a signed APK + an in-app updater.

## Start here when continuing work
1. Read **`docs/claude-memory/spendly-v2-project.md`** — the full, detailed
   accumulated knowledge (architecture, every feature, decisions, gotchas).
   It's the single most important file; skim it before making changes.
2. **`docs/HANDOFF.md`** — what's been built and how to do common tasks
   (build, release/update to friends, Firebase, keystore).
3. **`docs/RELEASING.md`** — the exact release/update steps.
4. **`docs/SETUP_FIREBASE.md`** — cloud-sync (Firebase) setup, already done.

## Architecture (quick orientation)
- **Clean architecture, 5 layers** under `lib/`: `domain/` (entities, value
  objects, repo interfaces), `data/` (Isar models, repo impls, remote sync,
  backup codec), `presentation/` (screens, widgets, one `SpendlyCubit` +
  `SpendlyState`), `core/` (theme, di, sync, utils, update).
- **State:** single `SpendlyCubit` (flutter_bloc) wiring repo streams into one
  immutable `SpendlyState`; derived figures are memoized `late final` getters.
- **Local DB:** `isar_community` 3.3.2 (NOT stock isar). After editing `@collection`
  models, regenerate: `dart run build_runner build`.
- **Theme:** `AppColors` is a getter façade over a swappable `AppPalette`
  (violet/ocean/emerald/orange/rose/amber × dark/light). Because tokens are
  non-const getters, **never wrap color-bearing widgets in `const`** (they'd
  freeze and not re-theme).
- **Money** is `double` but kept paise-precise via `Money.round2`/operators;
  splits use `core/utils/split_math.dart` (exact distribution). Transaction ids
  are UUIDv4.
- **Cloud sync** (Firebase, live): Firestore per-user `users/{uid}/…`;
  `google_sign_in` v6 (NOT v7 — v7's Credential Manager is broken on the target
  device); settings merge is field-level/data-preserving (see
  `core/sync/settings_merge.dart`).

## Conventions (don't break these)
- Use the themed top **toast** (`presentation/widgets/app_toast.dart`,
  `showToast(...)`), never `SnackBar`.
- Use `EmptyState` (`presentation/widgets/empty_state.dart`) for empty screens.
- Tests live in `test/`; run `flutter test` (currently green). The money/split/
  sync logic is covered — keep it that way when touching those.
- Build/run notes: debug runs don't tree-shake; **release builds MUST pass
  `--no-tree-shake-icons`** (category icons use dynamic IconData). Release APKs
  are **arm64-only** (`--target-platform android-arm64`, ~25 MB).

## Build & release one-liners
```bash
# Build a signed release APK (arm64, ~25 MB)
flutter build apk --release --no-tree-shake-icons --target-platform android-arm64

# Publish an update to friends (see docs/RELEASING.md for the full flow)
#   bump version in pubspec.yaml (+N MUST increase), build, then:
gh release create vX.Y.Z spendly.apk version.json --repo Praveen8104/spendly-releases --title "X.Y.Z"
```

## ⚠️ Critical, irreplaceable files (gitignored — must travel with the project)
- `android/app/spendly-release.keystore` + `android/key.properties`
  (password `spendly2026`) — the signing key. **If lost, you can never update
  existing installs again.** Back it up.
- `android/app/google-services.json` + `lib/firebase_options.dart` are not used;
  Firebase uses `google-services.json` (present) via the Gradle plugin.

## Current state
Feature-complete and shipping. Latest published release: **1.0.6 (build 9)** on
GitHub (`Praveen8104/spendly-releases`). All work was done on-device against a
connected Android phone; verify changes on a real device, not just tests.
