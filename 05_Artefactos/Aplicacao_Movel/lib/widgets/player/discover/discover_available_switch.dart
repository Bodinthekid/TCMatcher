// Interruptor "Available to play" do ecrã Discover.
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class DiscoverAvailableSwitch extends StatelessWidget {
  final bool availableToPlay;
  final ValueChanged<bool> onChanged;

  const DiscoverAvailableSwitch({
    super.key,
    required this.availableToPlay,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.circle, color: AppColors.statusAvailable, size: 10),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Available to Play',
              style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
          Switch.adaptive(
            value: availableToPlay,
            activeThumbColor: AppColors.accentCyan,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
