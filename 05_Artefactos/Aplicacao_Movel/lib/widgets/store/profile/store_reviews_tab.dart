import 'package:flutter/material.dart';
import '../../../models/store/store_profile_data.dart';
import '../../../theme/app_colors.dart';
import '../../player/profile/profile_rating_summary.dart';
import '../../player/profile/profile_review_card.dart';

class StoreReviewsTab extends StatelessWidget {
  final StoreProfileData storeData;

  /// Jogador que pode avaliar (participou num torneio terminado da loja).
  final VoidCallback? onRate;

  const StoreReviewsTab({super.key, required this.storeData, this.onRate});

  @override
  Widget build(BuildContext context) {
    final reviews = storeData.reviews;
    final mine = storeData.myRating;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileRatingSummary(rating: storeData.rating, ratingCount: storeData.ratingCount),
        if (onRate != null && storeData.canRate) ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: onRate,
              style: ElevatedButton.styleFrom(
                backgroundColor: mine == null ? AppColors.primaryPurple : AppColors.surfaceLight,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: Icon(mine == null ? Icons.star_outline_rounded : Icons.edit_outlined, size: 18),
              label: Text(
                mine == null ? 'Rate this store' : 'Edit my review (${mine.stars}/5)',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ] else if (!storeData.isOwnStore && onRate != null) ...[
          const SizedBox(height: 10),
          const Text(
            'Play a tournament at this store to leave a review.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
        const SizedBox(height: 18),
        const Text('Player reviews',
            style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (reviews.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('No store reviews yet',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
          )
        else
          ...List.generate(
            reviews.length,
            (i) => Column(
              children: [
                ProfileReviewCard(review: reviews[i]),
                if (i < reviews.length - 1) const Divider(color: AppColors.cardBorder, height: 1),
              ],
            ),
          ),
      ],
    );
  }
}
