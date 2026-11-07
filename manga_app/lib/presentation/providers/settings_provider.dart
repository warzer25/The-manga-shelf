import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/app_settings.dart';

/// In-memory settings for Stage 2.
///
/// Stage 3 replaces this with a Hive-backed notifier. The `SettingsNotifier`
/// API (setQuality, setPreferredSource, setStorageCap) stays identical, so
/// the Settings screen and Downloads screen won't change.
class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => const AppSettings();

  void setQuality(String quality) {
    state = state.copyWith(quality: quality);
  }

  void setPreferredSource(String sourceId) {
    state = state.copyWith(preferredSourceId: sourceId);
  }

  void setStorageCap(int bytes) {
    state = state.copyWith(storageCapBytes: bytes);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);