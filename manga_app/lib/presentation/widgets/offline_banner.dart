import 'package:flutter/material.dart';

/// Persistent banner shown when the device has no network.
///
/// Deliberately simple: no dismiss button, no animation. It's informational,
/// not interactive. It disappears on its own the moment connectivity returns
/// (the parent watches `isOfflineProvider`, which flips reactively).
///
/// **Not shown** on Library, Downloads, or Settings — those work perfectly
/// offline. Only Home and Search show it, because those are the only tabs
/// whose main content requires the network.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.amber.shade700,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.wifi_off, size: 16, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                "You're offline · Library & Downloads still work",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}