import 'package:equatable/equatable.dart';

/// User-configurable app settings.
///
/// Persisted to Hive in Stage 3 — for now, held in memory by a Riverpod
/// `Notifier`. The [copyWith] method supports immutable updates.
class AppSettings extends Equatable {
  const AppSettings({
    this.quality = 'data-saver',
    this.preferredSourceId = 'mangadex',
    this.storageCapBytes = 2 * 1024 * 1024 * 1024, // 2 GB
  });

  /// `'data'` (original) or `'data-saver'` (compressed).
  final String quality;

  /// Which manga source to search against by default.
  final String preferredSourceId;

  /// Soft cap for downloaded content. Eviction policy arrives in Stage 9.
  final int storageCapBytes;

  AppSettings copyWith({
    String? quality,
    String? preferredSourceId,
    int? storageCapBytes,
  }) {
    return AppSettings(
      quality: quality ?? this.quality,
      preferredSourceId: preferredSourceId ?? this.preferredSourceId,
      storageCapBytes: storageCapBytes ?? this.storageCapBytes,
    );
  }

  @override
  List<Object?> get props => [quality, preferredSourceId, storageCapBytes];
}