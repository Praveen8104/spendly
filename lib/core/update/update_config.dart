/// Where the in-app updater looks for the latest-version manifest.
///
/// Point this at a `version.json` hosted on GitHub Releases. Using the
/// `latest/download` path means it always resolves to your newest release, so
/// this URL never changes between updates:
///
///   `https://github.com/USER/REPO/releases/latest/download/version.json`
///
/// Leave empty to disable update checks.
const String kUpdateManifestUrl =
    'https://github.com/Praveen8104/spendly-releases/releases/latest/download/version.json';
