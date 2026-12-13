// Lista de avaliações do jogador.
import 'package:flutter/material.dart';
import '../../../data/player/mock_player_profiles.dart';
import '../../../models/player/player_profile_data.dart';
import '../../../screens/player/profile_screen.dart';
import '../../../theme/app_colors.dart';
import '../../shared/shared_widgets.dart';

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
                ratingCount > 0 ? rating.toStringAsFixed(1) : '0.0',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _stars(rating.round().clamp(0, 5)),
                  const SizedBox(height: 4),
                  Text(
                    '$ratingCount player evaluation${ratingCount == 1 ? '' : 's'}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (reviews.isEmpty)
          const Text(
            'No reviews yet.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          )
        else
          ...reviews.map((r) {
            final mockReviewer = r.reviewerName == null
                ? MockPlayerProfiles.byKey(r.reviewerKey)
                : null;
            final displayName = r.reviewerName ?? mockReviewer?.name ?? r.reviewerKey;
            final displayUsername =
                r.reviewerUsername ?? mockReviewer?.username ?? r.reviewerKey;
            final displayAvatar = r.reviewerAvatarUrl ?? mockReviewer?.avatarUrl ?? '';

            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: r.reviewerId != null && r.reviewerId! > 0
                  ? () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProfileScreen(
                            userId: r.reviewerId,
                            name: displayName,
                            handleAndLocation: '@$displayUsername',
                            avatarUrl: displayAvatar,
                            showBackButton: true,
                          ),
                        ),
                      )
                  : null,
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UserAvatar(
                      imageUrl: displayAvatar,
                      size: 38,
                      statusColor: AppColors.accentCyan,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  displayName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _stars(r.rating),
                            ],
                          ),
                          Text(
                            r.createdAtLabel != null && r.createdAtLabel!.isNotEmpty
                                ? '@$displayUsername · ${r.createdAtLabel}'
                                : '@$displayUsername',
                            style: const TextStyle(
                              color: AppColors.accentCyan,
                              fontSize: 11.5,
                            ),
                          ),
                          if (r.review.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              r.review,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
