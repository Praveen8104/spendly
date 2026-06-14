import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/sync/sync_config.dart';

/// Wraps Google Sign-In (v6 classic flow) + Firebase Auth so the rest of the
/// app deals only with a simple sign-in/out API and the current account email.
///
/// v6 uses the full-screen Google account picker (not the v7 Credential Manager
/// bottom sheet), which is far more reliable across OEM Android skins.
class AuthService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    // Web client ID → makes Google return an idToken Firebase will accept.
    serverClientId:
        kGoogleServerClientId.isEmpty ? null : kGoogleServerClientId,
    scopes: const ['email'],
  );

  User? get currentUser => FirebaseAuth.instance.currentUser;
  bool get isSignedIn => currentUser != null;
  String? get email => currentUser?.email;

  Stream<User?> authStateChanges() => FirebaseAuth.instance.authStateChanges();

  /// Primes Google Play Services' sign-in client in the background so the first
  /// interactive [signInWithGoogle] opens the account picker without the
  /// cold-start delay. Safe to call when already signed out (returns null).
  Future<void> warmUp() async {
    try {
      await _googleSignIn.signInSilently(suppressErrors: true);
    } catch (_) {
      // Best-effort only.
    }
  }

  /// Interactive Google sign-in, then exchange Google tokens for a Firebase
  /// credential. Returns the signed-in [User]. Throws if the user cancels.
  Future<User> signInWithGoogle() async {
    final account = await _googleSignIn.signIn();
    if (account == null) {
      throw Exception('Sign-in cancelled');
    }
    final auth = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      idToken: auth.idToken,
      accessToken: auth.accessToken,
    );
    final result =
        await FirebaseAuth.instance.signInWithCredential(credential);
    final user = result.user;
    if (user == null) throw Exception('Firebase sign-in failed');
    return user;
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Ignore — the Firebase sign-out below is what governs sync state.
    }
    await FirebaseAuth.instance.signOut();
  }
}
