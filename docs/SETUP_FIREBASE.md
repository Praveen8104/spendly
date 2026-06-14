# Enabling Cloud Sync (Firebase)

The app ships fully working **offline**. Cloud sync (Google sign-in + Firestore)
is built in but stays inert until you complete this one-time setup. Settings →
Cloud Sync currently shows *"Not configured on this build."*

## 1. Create a Firebase project
1. Go to <https://console.firebase.google.com> → **Add project**.
2. In the project, open **Build → Firestore Database → Create database**
   (Production mode is fine).
3. Open **Build → Authentication → Get started → Sign-in method → Google →
   Enable**, then save.

## 2. Connect this app to the project
Install the CLIs once, then configure from the project root:

```bash
dart pub global activate flutterfire_cli      # one-time
flutterfire configure                          # run in Spendly_V2/
```

Pick your Firebase project and the **Android** platform when prompted
(application id is `com.spendly.spendly_v2`). This generates
`lib/firebase_options.dart` (overwriting the placeholder) and registers the app.

## 3. Register the Android signing key (needed for Google Sign-In)
Google Sign-In needs your app's SHA-1/SHA-256 fingerprints:

```bash
cd android && ./gradlew signingReport          # copy the SHA-1 and SHA-256
```

In Firebase console → **Project settings → Your apps → Android app → Add
fingerprint**, paste both. (Do this for the **debug** key now; add your
**release** key's fingerprints before distributing a release build.)

## 4. Flip two switches in code
In `lib/core/sync/sync_config.dart`:

```dart
const bool kFirebaseConfigured = true;          // was false
const String kGoogleServerClientId = 'XXXX.apps.googleusercontent.com';
```

`kGoogleServerClientId` is the **Web client ID** from Firebase console →
Authentication → Sign-in method → Google → *Web SDK configuration*.

## 5. Firestore security rules
So each user only reads/writes their own data, set rules to:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```

## 6. Rebuild
```bash
flutter build apk --release --no-tree-shake-icons
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Now **Settings → Cloud Sync** shows **Sign in with Google**. On sign-in the app
does a two-way merge (last-write-wins for transactions; merges categories,
friends and settings), and afterwards every change is pushed automatically.
**Sync now** re-pulls remote changes from other devices.

### Notes / current limitations
- **Goals are not synced yet** — the remote interface doesn't cover them.
- Sync is merge-on-sign-in + push-on-write + manual **Sync now** (no live
  realtime listener yet — re-open or tap Sync now to pull others' changes).
- Cloud data shape matches the JSON backup format (`BackupCodec`).
