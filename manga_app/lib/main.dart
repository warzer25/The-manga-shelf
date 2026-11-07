import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'data/remote/manga_api_client.dart';
import 'data/remote/manga_repository_impl.dart';
import 'data/local/hive_library_repository.dart';
import 'presentation/providers/repository_providers.dart';
import 'presentation/router/app_router.dart';

Future<void> main() async {
  // Required before Hive.initFlutter() — makes the binding available so
  // platform channels can be called before runApp().
  WidgetsFlutterBinding.ensureInitialized();

  // Find the platform-specific storage directory and initialize Hive.
  await Hive.initFlutter();

  // Open the two boxes we need for Stage 3. Both opened BEFORE runApp so
  // the first frame can already read persisted data — Library and the
  // continue-reading shelf render with content on cold start, no flash.
  final favoritesBox = await Hive.openBox<dynamic>('favorites');
  final progressBox = await Hive.openBox<dynamic>('progress');

  runApp(
    ProviderScope(
      overrides: [
        libraryRepositoryProvider.overrideWithValue(
          HiveLibraryRepository(favoritesBox, progressBox),
        ),
        mangaRepositoryProvider.overrideWithValue(
          MangaRepositoryImpl(
            MangaApiClient(baseUrl: 'https://worker.warzer97.workers.dev'),
          ),
        ),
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