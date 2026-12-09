import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../shared/shared_widgets.dart';

class MatchmakingStatusBanner extends StatelessWidget {
  const MatchmakingStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF231D49), Color(0xFF191630)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primaryPurple.withValues(alpha: 0.6), width: 1.2),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const StatusBadge(
                label: 'Available to Play',
                dotColor: AppColors.statusAvailable,
                backgroundColor: Color(0xFF2E2759),
              ),
              Row(
                children: [
                  Container(
                    width: 7, height: 7,
                    decoration: const BoxDecoration(color: AppColors.accentCyan, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  const Text('12 nearby', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF332024),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.magicOrange.withValues(alpha: 0.5)),
                ),
                child: const Icon(Icons.local_fire_department_outlined, color: AppColors.magicOrange, size: 26),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Magic: The Gathering', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                    SizedBox(height: 3),
                    Text('Commander · Casual', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ],
                ),
              ),
              const Icon(Icons.edit_outlined, color: AppColors.accentCyan, size: 20),
            ],
          ),
        ],
      ),
    );
  }
}
