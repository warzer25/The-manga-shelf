import 'package:equatable/equatable.dart';

class AppSettings extends Equatable {
  const AppSettings({
    this.themeMode = 'dark',
    this.quality = 'data-saver',
    this.preferredSourceId = 'mangadex',
    this.storageCapBytes = 2 * 1024 * 1024 * 1024,
    this.showAdultContent = false,
  });

  final String themeMode;
  final String quality;
  final String preferredSourceId;
  final int storageCapBytes;

  /// When true, search results and Home carousels include `erotica` and
  /// `pornographic` rated manga. Off by default.
  final bool showAdultContent;

  bool get isDark => themeMode == 'dark';

  AppSettings copyWith({
    String? themeMode,
    String? quality,
    String? preferredSourceId,
    int? storageCapBytes,
    bool? showAdultContent,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      quality: quality ?? this.quality,
      preferredSourceId: preferredSourceId ?? this.preferredSourceId,
      storageCapBytes: storageCapBytes ?? this.storageCapBytes,
      showAdultContent: showAdultContent ?? this.showAdultContent,
    );
  }

  @override
  List<Object?> get props => [
        themeMode,
        quality,
        preferredSourceId,
        storageCapBytes,
        showAdultContent,
      ];
}