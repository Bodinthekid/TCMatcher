// Separador dos próximos torneios da loja.
import 'package:flutter/material.dart';
import '../../../models/store/store_profile_data.dart';
import '../../../theme/app_colors.dart';
import '../../shared/profile_stat_card.dart';
import 'store_tournament_card.dart';

class StoreTournamentsTab extends StatelessWidget {
  final StoreProfileData storeData;

  const StoreTournamentsTab({super.key, required this.storeData});

  Widget _empty(String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
      );

  @override
  Widget build(BuildContext context) {
    final upcoming = storeData.upcomingTournaments;
    final past = storeData.pastTournaments;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Store overview',
            style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Row(
          children: [
            ProfileStatCard(value: upcoming.length.toString(), label: 'upcoming'),
            const SizedBox(width: 10),
            ProfileStatCard(value: storeData.playersHosted.toString(), label: 'players hosted'),
            const SizedBox(width: 10),
            ProfileStatCard(value: storeData.tablesCount.toString(), label: 'play tables'),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Upcoming tournaments',
                style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
            Text('${upcoming.length} scheduled',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 12),
        if (upcoming.isEmpty)
          _empty(storeData.isOwnStore
              ? 'No upcoming tournaments. Create one in the Events tab.'
              : 'No upcoming tournaments scheduled')
        else
          ...upcoming.map((t) => StoreTournamentCard(tournament: t)),
        if (past.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text('Past tournaments',
              style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          ...past.take(10).map((t) => StoreTournamentCard(tournament: t)),
        ],
      ],
    );
  }
}
