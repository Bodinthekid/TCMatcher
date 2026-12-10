import 'package:flutter/material.dart';
import '../../../controllers/player/player_presence_controller.dart';
import '../../../theme/app_colors.dart';

class StatusOption {
  final PlayerPresenceStatus presenceStatus;
  final String label;
  final String subtitle;
  final Color color;
  final Color bg;

  const StatusOption({
    required this.presenceStatus,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.bg,
  });
}

const List<StatusOption> kStatusOptions = [
  StatusOption(
    presenceStatus: PlayerPresenceStatus.online,
    label: 'Online',
    subtitle: 'Visible & open to match requests while using the app',
    color: AppColors.statusOnline,
    bg: Color(0xFF11352B),
  ),
  StatusOption(
    presenceStatus: PlayerPresenceStatus.availableToPlay,
    label: 'Available to Play',
    subtitle: 'Visible & open to match requests, even in background',
    color: AppColors.statusAvailable,
    bg: Color(0xFF282254),
  ),
  StatusOption(
    presenceStatus: PlayerPresenceStatus.offline,
    label: 'Offline',
    subtitle: 'Stops sharing location & hides from nearby discovery',
    color: AppColors.statusOffline,
    bg: AppColors.surfaceLight,
  ),
];

/// Devolve a [StatusOption] correspondente a um [PlayerPresenceStatus].
StatusOption statusOptionForPresence(PlayerPresenceStatus presenceStatus) {
  return kStatusOptions.firstWhere(
    (opt) => opt.presenceStatus == presenceStatus,
    orElse: () => kStatusOptions.last,
  );
}

/// Devolve a [StatusOption] correspondente ao texto atual do status.
StatusOption statusOptionForLabel(String label) {
  final normalized = label.trim().toLowerCase();
  return kStatusOptions.firstWhere(
    (opt) => opt.label.toLowerCase() == normalized,
    orElse: () => kStatusOptions.last,
  );
}

void showProfileStatusSheet({
  required BuildContext context,
  required String currentLabel,
  required Future<void> Function(StatusOption) onSelect,
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Change Status',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ...kStatusOptions.map((opt) {
            final selected =
                currentLabel.trim().toLowerCase() == opt.label.toLowerCase();
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(radius: 7, backgroundColor: opt.color),
              title: Text(
                opt.label,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              subtitle: Text(
                opt.subtitle,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              trailing: selected
                  ? const Icon(Icons.check_rounded, color: AppColors.accentCyan)
                  : null,
              onTap: () async {
                Navigator.pop(ctx);
                await onSelect(opt);
              },
            );
          }),
        ],
      ),
    ),
  );
}