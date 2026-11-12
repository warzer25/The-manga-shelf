import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'data/local/download_file_store.dart';
import 'data/local/hive_download_repository.dart';
import 'data/local/hive_library_repository.dart';
import 'data/remote/manga_api_client.dart';
import 'data/remote/manga_repository_impl.dart';
import 'presentation/providers/repository_providers.dart';
import 'presentation/router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  // Open all three boxes before runApp — first frame renders with data.
  final favoritesBox = await Hive.openBox<dynamic>('favorites');
  final progressBox = await Hive.openBox<dynamic>('progress');
  final downloadsBox = await Hive.openBox<dynamic>('downloads');

  // File store root: <app-documents>/downloads
  final docsDir = await getApplicationDocumentsDirectory();
  final downloadFileStore = DownloadFileStore(
    rootDir: Directory('${docsDir.path}/downloads'),
  );

  final downloadRepository = HiveDownloadRepository(
    downloadsBox,
    downloadFileStore,
  );

  // Flip any ghost "downloading" records from a previous crash to "paused".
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

class MangaApp extends StatelessWidget {
  const MangaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Manga App',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      routerConfig: createRouter(),
    );
  }
}
