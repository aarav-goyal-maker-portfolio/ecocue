import 'dart:convert';
import 'dart:io';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:ecohealth/services/api_service.dart';

class VersionService {
  /// Real installed version from the platform (single source of truth:
  /// pubspec.yaml -> build metadata). The old hardcoded constant silently
  /// went stale between releases, which is why minVersion could never be
  /// raised safely.
  static Future<String> getCurrentVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }

  /// Checks if the app needs to be updated
  /// Returns true if an update is required, false otherwise
  static Future<bool> checkUpdateRequired() async {
    try {
      final currentVersion = await getCurrentVersion();
      final platform = Platform.isIOS ? 'ios' : 'android';
      final response = await http
          .get(
            Uri.parse('${ApiService.baseUrl}/api/app-version?platform=$platform'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final minVersion = data['minVersion'] as String?;

        if (minVersion != null) {
          return _isVersionLower(currentVersion, minVersion);
        }
      }

      // If we can't determine the version requirement, allow the app to continue
      return false;
    } catch (e) {
      // On network error or timeout, allow the app to continue
      // The connectivity check will handle offline scenarios
      return false;
    }
  }

  /// Compares two semantic version strings
  /// Returns true if version1 is lower than version2
  static bool _isVersionLower(String version1, String version2) {
    final v1Parts =
        version1.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final v2Parts =
        version2.split('.').map((e) => int.tryParse(e) ?? 0).toList();

    // Pad with zeros if needed
    while (v1Parts.length < 3) {
      v1Parts.add(0);
    }
    while (v2Parts.length < 3) {
      v2Parts.add(0);
    }

    // Compare major, minor, patch
    for (int i = 0; i < 3; i++) {
      if (v1Parts[i] < v2Parts[i]) return true;
      if (v1Parts[i] > v2Parts[i]) return false;
    }

    return false; // Versions are equal
  }
}
