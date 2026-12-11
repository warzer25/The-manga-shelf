import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';

class UpdateService {
  UpdateService._();

  static const _versionUrl =
      'https://worker.warzer97.workers.dev/version.json';

  /// Fetches version.json, compares with installed version, and if newer,
  /// downloads the APK and triggers the Android install prompt.
  static Future<void> checkForUpdate(BuildContext context) async {
    try {
      debugPrint('[Update] Fetching version.json...');
      final res = await http.get(Uri.parse(_versionUrl)).timeout(const Duration(seconds: 10));
      debugPrint('[Update] status: ${res.statusCode}');
      if (res.statusCode != 200) return;

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final remoteVersion = (data['version'] as String?)?.trim();
      final apkUrl = (data['apkUrl'] as String?)?.trim();
      debugPrint('[Update] remote: $remoteVersion, url: $apkUrl');
      if (remoteVersion == null || apkUrl == null) return;

      final info = await PackageInfo.fromPlatform();
      debugPrint('[Update] installed: ${info.version}');
      if (!_isNewer(remoteVersion, info.version)) {
        debugPrint('[Update] Up to date.');
        return;
      }

      if (!context.mounted) {
        debugPrint('[Update] context unmounted before dialog.');
        return;
      }

      debugPrint('[Update] Showing dialog...');
      final confirmed = await _showDialog(context, remoteVersion);
      if (confirmed != true) return;

      if (!context.mounted) return;
      debugPrint('[Update] Starting OTA download...');
      _runUpdate(context, apkUrl);
    } catch (e) {
      debugPrint('[Update] ERROR: $e');
    }
  }
  /// Compares dotted version strings like "1.2.10" vs "1.2.9".
  static bool _isNewer(String remote, String current) {
    final r = remote.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final c = current.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final len = r.length > c.length ? r.length : c.length;
    for (var i = 0; i < len; i++) {
      final rv = i < r.length ? r[i] : 0;
      final cv = i < c.length ? c[i] : 0;
      if (rv != cv) return rv > cv;
    }
    return false;
  }

  static Future<bool?> _showDialog(BuildContext context, String version) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update available'),
        content: Text('Version $version is available. Update now?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Later'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  static void _runUpdate(BuildContext context, String apkUrl) {
    final progress = ValueNotifier<double?>(null);
    final message = ValueNotifier<String>('Downloading…');

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Downloading update'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<double?>(
              valueListenable: progress,
              builder: (_, value, _) => LinearProgressIndicator(value: value),
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<String>(
              valueListenable: message,
              builder: (_, text, _) => Text(text, style: const TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ),
    );

    OtaUpdate()
        .execute(
          apkUrl,
          destinationFilename: 'yomi-update.apk',
        )
        .listen(
      (event) {
        switch (event.status) {
          case OtaStatus.DOWNLOADING:
            final done = int.tryParse(event.value ?? '');
            if (done != null) {
              // ota_update reports progress 0-100.
              progress.value = done / 100.0;
              message.value = 'Downloading… $done%';
            }
            break;
          case OtaStatus.INSTALLING:
            progress.value = 1.0;
            message.value = 'Opening installer…';
            break;
          case OtaStatus.PERMISSION_NOT_GRANTED_ERROR:
            message.value = 'Allow install from unknown sources in Settings.';
            break;
          case OtaStatus.CANCELED:
            message.value = 'Cancelled';
            break;
          case OtaStatus.ALREADY_RUNNING_ERROR:
            message.value = 'Update already in progress.';
            break;
          default:
            break;
        }
      },
      onError: (e) {
        message.value = 'Download failed: $e';
      },
    ).onDone(() {
      // Android shows its own install prompt; dismiss our dialog after
      // a short delay so the user sees the "Opening installer…" state.
      Future.delayed(const Duration(seconds: 1), () {
        if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      });
    });
  }
}