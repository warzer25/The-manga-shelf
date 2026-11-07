import 'package:flutter/material.dart';

import '../../domain/entities/app_failure.dart';

/// Universal error widget.
///
/// Accepts any thrown error and renders the appropriate icon, title, and
/// user-facing message. If the error is an [AppFailure] (which the API
/// client throws), the subtype drives the presentation — a Wi-Fi icon for
/// offline, a clock for timeout, etc. Anything else falls back to a
/// generic error view.
///
/// The [onRetry] button is auto-hidden for failures that aren't retryable
/// (e.g., [OfflineFailure] — retrying without network just fails again).
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = error is AppFailure ? error as AppFailure : null;

    final icon = failure == null
        ? Icons.error_outline
        : switch (failure) {
      OfflineFailure() => Icons.wifi_off,
      TimeoutFailure() => Icons.hourglass_bottom,
      RateLimitFailure() => Icons.timer_outlined,
      NotFoundFailure() => Icons.search_off,
      ServerFailure() => Icons.cloud_off,
      BadRequestFailure() => Icons.warning_amber,
      UnknownFailure() => Icons.error_outline,
    };

    final message = failure?.userMessage ?? 'Something went wrong.\n$error';
    final showRetry = onRetry != null && (failure?.canRetry ?? true);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Colors.grey.shade600),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14),
            ),
            if (showRetry) ...[
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: onRetry,
                child: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}