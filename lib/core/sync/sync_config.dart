/// Build-time flags for the optional Firebase cloud-sync feature.
///
/// The app ships fully functional OFFLINE. Cloud sync stays inert until you
/// complete the one-time Firebase setup (see docs/SETUP_FIREBASE.md), then flip
/// [kFirebaseConfigured] to true.
library;

/// Cloud sync is configured: `android/app/google-services.json` is present and
/// the google-services Gradle plugin is applied. Firestore + Google Sign-In are
/// enabled in the Firebase console (project spendly-b718e).
const bool kFirebaseConfigured = true;

/// The OAuth **Web** client ID from your Firebase project
/// (Firebase console → Authentication → Sign-in method → Google → Web SDK
/// configuration → "Web client ID"). Required so Google Sign-In returns an
/// idToken that Firebase Auth will accept. Leave empty until configured.
const String kGoogleServerClientId =
    '470518312710-aib2eb0snjao5miamh8ct12ov1tq92ua.apps.googleusercontent.com';
