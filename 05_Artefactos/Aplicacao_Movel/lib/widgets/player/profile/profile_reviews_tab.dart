import 'package:flutter/material.dart';
import '../../../data/player/mock_player_profiles.dart';
import '../../../models/player/player_profile_data.dart';
import '../../../theme/app_colors.dart';

class ProfileReviewsTab extends StatelessWidget {
  final double rating;
  final int ratingCount;
  final List<PlayerReviewData> reviews;

  const ProfileReviewsTab({
    super.key,
    required this.rating,
    required this.ratingCount,
    required this.reviews,
  });

  Widget _stars(int count) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          5,
          (i) => Icon(
            i < count ? Icons.star_rounded : Icons.star_border_rounded,
            color: AppColors.pokemonGold,
            size: 16,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              Text(
                rating.toStringAsFixed(1),
                style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _stars(rating.round()),
                  const SizedBox(height: 4),
                  Text(
                    '$ratingCount player evaluations',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (reviews.isEmpty)
          const Text('No reviews yet.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13))
        else
          ...reviews.map((r) {
            final reviewer = MockPlayerProfiles.byKey(r.reviewerKey);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        reviewer?.name ?? r.reviewerKey,
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      _stars(r.rating),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    r.review,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.35),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}