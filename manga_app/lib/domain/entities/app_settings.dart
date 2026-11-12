import 'package:equatable/equatable.dart';

/// User-configurable app settings. Persisted to Hive via SettingsNotifier.
class AppSettings extends Equatable {
  const AppSettings({
    this.themeMode = 'dark', // 'dark' | 'light'
    this.quality = 'data-saver',
    this.preferredSourceId = 'mangadex',
    this.storageCapBytes = 2 * 1024 * 1024 * 1024, // 2 GB
  });

  /// `'dark'` or `'light'`. Default: dark.
  final String themeMode;

  /// `'data'` (original) or `'data-saver'` (compressed).
  final String quality;

  /// Which manga source to search against by default.
  final String preferredSourceId;

  /// Soft cap for downloaded content.
  final int storageCapBytes;

  bool get isDark => themeMode == 'dark';

  AppSettings copyWith({
    String? themeMode,
    String? quality,
    String? preferredSourceId,
    int? storageCapBytes,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      quality: quality ?? this.quality,
      preferredSourceId: preferredSourceId ?? this.preferredSourceId,
      storageCapBytes: storageCapBytes ?? this.storageCapBytes,
    );
  }

  @override
  List<Object?> get props =>
      [themeMode, quality, preferredSourceId, storageCapBytes];
}