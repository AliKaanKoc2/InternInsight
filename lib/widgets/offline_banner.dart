import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../providers/experience_provider.dart';

/// Text for the banner, e.g. "Offline. Showing data from 24 Dec, 14:05."
String offlineMessage(DateTime? lastSyncedAt) {
  if (lastSyncedAt == null) {
    return 'Offline. The data may be out of date.';
  }
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final time = lastSyncedAt.toLocal();
  final minute = time.minute.toString().padLeft(2, '0');
  return 'Offline. Showing data from ${time.day} ${months[time.month - 1]}, '
      '${time.hour}:$minute.';
}

/// Puts a banner under every screen while the app shows saved data. It
/// disappears by itself when Firestore reconnects and refreshes the list.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExperienceProvider>();
    final isOffline = provider.isOffline;

    return Column(
      children: [
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: isOffline,
            child: child,
          ),
        ),
        if (isOffline)
          Material(
            color: AppColors.warning,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_off, size: 18, color: Colors.white),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        offlineMessage(provider.lastSyncedAt),
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
