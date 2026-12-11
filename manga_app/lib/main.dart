import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'core/theme/app_theme.dart';
import 'data/local/download_file_store.dart';
import 'data/local/hive_download_repository.dart';
import 'data/local/hive_library_repository.dart';
import 'data/remote/manga_api_client.dart';
import 'data/remote/manga_repository_impl.dart';
import 'presentation/providers/repository_providers.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/router/app_router.dart';
import 'core/update_service.dart';
import 'package:go_router/go_router.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  final favoritesBox = await Hive.openBox<dynamic>('favorites');
  final progressBox = await Hive.openBox<dynamic>('progress');
  final downloadsBox = await Hive.openBox<dynamic>('downloads');
  await Hive.openBox<dynamic>('settings');

  final docsDir = await getApplicationDocumentsDirectory();
  final downloadFileStore = DownloadFileStore(
    rootDir: Directory('${docsDir.path}/downloads'),
  );

  final downloadRepository = HiveDownloadRepository(
    downloadsBox,
    downloadFileStore,
  );

  await downloadRepository.reconcileOnStartup();

  runApp(
    ProviderScope(
      overrides: [
        libraryRepositoryProvider.overrideWithValue(
          HiveLibraryRepository(favoritesBox, progressBox),
        ),
        mangaApiClientProvider.overrideWithValue(
          MangaApiClient(baseUrl: 'https://worker.warzer97.workers.dev'),
        ),
        mangaRepositoryProvider.overrideWith((ref) {
          return MangaRepositoryImpl(ref.watch(mangaApiClientProvider));
        }),
        downloadRepositoryProvider.overrideWithValue(downloadRepository),
      ],
      child: const MangaApp(),
    ),
  );
}

class MangaApp extends ConsumerStatefulWidget {
  const MangaApp({super.key});

  @override
  ConsumerState<MangaApp> createState() => _MangaAppState();
}

class _MangaAppState extends ConsumerState<MangaApp> {
  late final GoRouter _router = createRouter();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = rootNavigatorKey.currentContext;
      if (ctx != null) {
        UpdateService.checkForUpdate(ctx);
      } else {
        debugPrint('[Update] rootNavigatorKey.currentContext is null');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(
      settingsProvider.select((s) => s.themeMode),
    );

    return MaterialApp.router(
      title: 'Manga Shelf',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode == 'light' ? ThemeMode.light : ThemeMode.dark,
      routerConfig: _router,
    );
  }
}