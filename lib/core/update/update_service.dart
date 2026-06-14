import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'update_config.dart';

/// Details of an available update, parsed from the hosted `version.json`.
class UpdateInfo {
  final String version; // e.g. "1.0.1"
  final int build; // versionCode
  final String notes;
  final String apkUrl; // direct HTTPS download URL

  const UpdateInfo({
    required this.version,
    required this.build,
    required this.notes,
    required this.apkUrl,
  });

  factory UpdateInfo.fromJson(Map<String, dynamic> j) => UpdateInfo(
        version: j['version'] as String? ?? '',
        build: (j['build'] as num?)?.toInt() ?? 0,
        notes: j['notes'] as String? ?? '',
        apkUrl: j['apkUrl'] as String? ?? '',
      );
}

/// Sideloaded over-the-air updates: reads a version manifest hosted on GitHub
/// Releases (or any static HTTPS host), compares it to the running build, and
/// downloads + launches the installer for a newer APK.
///
/// Hosting (per release): publish a GitHub Release with two assets —
///   - `spendly.apk` (the signed APK)
///   - `version.json`:
///       {"version":"1.0.1","build":3,"notes":"What's new…",
///        "apkUrl":"https://github.com/USER/REPO/releases/latest/download/spendly.apk"}
/// and point [kUpdateManifestUrl] at that release's version.json.
class UpdateService {
  /// Returns an [UpdateInfo] when the manifest advertises a higher build than
  /// the installed one, otherwise null. Never throws (offline / unconfigured →
  /// null, so the app just doesn't prompt).
  Future<UpdateInfo?> checkForUpdate() async {
    if (kUpdateManifestUrl.isEmpty) return null;
    try {
      final info = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(info.buildNumber) ?? 0;

      final resp = await http
          .get(Uri.parse(kUpdateManifestUrl))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return null;
      // Decode as UTF-8 explicitly — http defaults to Latin-1 when the server
      // sends no charset (GitHub doesn't), which would mojibake non-ASCII notes.
      final json =
          jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      final update = UpdateInfo.fromJson(json);

      if (update.build > currentBuild && update.apkUrl.isNotEmpty) {
        return update;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Streams the update APK to local storage (reporting 0..1 progress) and
  /// opens it so Android shows the install prompt. Throws on failure.
  Future<void> downloadAndInstall(
    UpdateInfo update, {
    void Function(double progress)? onProgress,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/spendly-${update.version}.apk');
    if (await file.exists()) await file.delete();

    final client = http.Client();
    try {
      final resp =
          await client.send(http.Request('GET', Uri.parse(update.apkUrl)));
      if (resp.statusCode != 200) {
        throw Exception('Download failed (${resp.statusCode})');
      }
      final total = resp.contentLength ?? 0;
      var received = 0;
      final sink = file.openWrite();
      await for (final chunk in resp.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress?.call(received / total);
      }
      await sink.close();
    } finally {
      client.close();
    }

    final result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done) {
      throw Exception(result.message);
    }
  }
}
