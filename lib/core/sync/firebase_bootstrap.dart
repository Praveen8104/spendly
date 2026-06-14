import 'package:firebase_core/firebase_core.dart';

import 'sync_config.dart';

/// True once Firebase has been successfully initialized. Stays false when the
/// app is unconfigured (the default) or init fails, so the rest of the app
/// transparently falls back to offline-only behavior.
bool firebaseReady = false;

/// Attempts to initialize Firebase when [kFirebaseConfigured] is on. Native
/// config is supplied by `android/app/google-services.json` (processed by the
/// google-services Gradle plugin), so no Dart options are needed. Never throws.
Future<void> bootstrapFirebase() async {
  if (!kFirebaseConfigured) return;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (_) {
    firebaseReady = false;
  }
}
