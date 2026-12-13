// Cabeçalho do ecrã de matchmaking.
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../shared/shared_widgets.dart';

class MatchmakingHeader extends StatelessWidget {
  final VoidCallback onSettingsTap;

  const MatchmakingHeader({super.key, required this.onSettingsTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'MATCHMAKING',
              style: TextStyle(
                color: AppColors.accentCyan,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Find a match',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
        ),
        const SizedBox(width: 12),
        HeaderIconButton(icon: Icons.settings_outlined, onTap: onSettingsTap),
      ],
    );
  }
}