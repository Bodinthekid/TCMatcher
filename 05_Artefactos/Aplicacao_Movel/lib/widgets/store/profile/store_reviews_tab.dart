import 'package:flutter/material.dart';
import '../../../models/store/store_profile_data.dart';
import '../../../theme/app_colors.dart';
import '../../player/profile/profile_rating_summary.dart';
import '../../player/profile/profile_review_card.dart';

class StoreReviewsTab extends StatelessWidget {
  final StoreProfileData storeData;
  const StoreReviewsTab({super.key, required this.storeData});

  @override
  Widget build(BuildContext context) {
    final reviews = storeData.reviews;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileRatingSummary(rating: storeData.rating, ratingCount: storeData.ratingCount),
        const SizedBox(height: 18),
        const Text('Player reviews', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        if (reviews.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Text('No store reviews yet', style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
          )
        else
          ...List.generate(reviews.length, (i) => Column(
            children: [
              ProfileReviewCard(review: reviews[i]),
              if (i < reviews.length - 1) const Divider(color: AppColors.cardBorder, height: 1),
            ],
          )),
      ],
    );
  }
}
