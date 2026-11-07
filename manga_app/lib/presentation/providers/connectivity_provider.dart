import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Three-way connection state.
///
/// **Not** a simple `bool` because "unknown" is a real state — it's what
/// the app sees before the first platform callback arrives. Treating
/// "unknown" as "online" prevents spurious offline banners on startup.
enum ConnectionStatus { online, offline, unknown }

/// Watches the device's radio state.
///
/// **Important caveat:** this reflects the *radio* state, not the Worker's
/// reachability. Wi-Fi connected but Worker down = still "online" here.
/// Screens should treat this as a *hint* for messaging — the actual HTTP
/// response is what determines whether a request succeeded.
///
/// The pattern:
///   - `connectivityProvider` → drives the global banner and auto-heal
///   - Individual HTTP responses → drive per-screen error messages
///
/// They work together: the banner warns "you're offline," but if the Worker
/// is down while Wi-Fi is up, the banner stays hidden and the screen shows
/// "server unreachable" instead.
final connectivityProvider = StreamProvider<ConnectionStatus>((ref) async* {
  final connectivity = Connectivity();

  // Initial snapshot before the stream starts emitting.
  yield _map(await connectivity.checkConnectivity());

  // Subscribe to changes.
  await for (final results in connectivity.onConnectivityChanged) {
    yield _map(results);
  }
});

ConnectionStatus _map(List<ConnectivityResult> results) {
  if (results.isEmpty) return ConnectionStatus.offline;
  if (results.every((r) => r == ConnectivityResult.none)) {
    return ConnectionStatus.offline;
  }
  return ConnectionStatus.online;
}

/// Convenience: `true` when the device has no active connection.
///
/// `unknown` resolves to `false` — we don't show the offline banner until
/// we have proof of being offline. Better to briefly show stale content
/// than to flash a banner on startup.
final isOfflineProvider = Provider<bool>((ref) {
  final status = ref.watch(connectivityProvider);
  return status.when(
    data: (s) => s == ConnectionStatus.offline,
    loading: () => false,
    error: (_, _) => false,
  );
});