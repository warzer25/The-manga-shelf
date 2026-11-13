import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../domain/entities/app_settings.dart';

class SettingsNotifier extends Notifier<AppSettings> {
  Box<dynamic> get _box => Hive.box<dynamic>('settings');

  @override
  AppSettings build() {
    return AppSettings(
      themeMode: _box.get('themeMode', defaultValue: 'dark') as String,
      quality: _box.get('quality', defaultValue: 'data-saver') as String,
      preferredSourceId:
          _box.get('preferredSourceId', defaultValue: 'mangadex') as String,
      storageCapBytes:
          _box.get('storageCapBytes', defaultValue: 2 * 1024 * 1024 * 1024)
              as int,
      showAdultContent:
          _box.get('showAdultContent', defaultValue: false) as bool,
    );
  }

  void setThemeMode(String mode) {
    _box.put('themeMode', mode);
    state = state.copyWith(themeMode: mode);
  }

  void setQuality(String quality) {
    _box.put('quality', quality);
    state = state.copyWith(quality: quality);
  }

  void setPreferredSource(String sourceId) {
    _box.put('preferredSourceId', sourceId);
    state = state.copyWith(preferredSourceId: sourceId);
  }

  void setStorageCap(int bytes) {
    _box.put('storageCapBytes', bytes);
    state = state.copyWith(storageCapBytes: bytes);
  }

  void setShowAdultContent(bool value) {
    _box.put('showAdultContent', value);
    state = state.copyWith(showAdultContent: value);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);