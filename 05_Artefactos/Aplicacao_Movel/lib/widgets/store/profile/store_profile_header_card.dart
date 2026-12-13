import 'package:flutter/material.dart';
import '../../../models/store/store_profile_data.dart';
import '../../../screens/store/edit_store_profile_screen.dart';
import '../../../theme/app_colors.dart';
import '../../shared/open_direct_message.dart';
import 'store_profile_banner.dart';

class StoreProfileHeaderCard extends StatelessWidget {
  final StoreProfileData storeData;
  final bool isEditable;
  final bool showBackButton;
  final VoidCallback? onMenuTap;
  final ValueChanged<StoreProfileData> onStoreEdited;

  /// Abre o ecrã para ligar a loja ao Google Maps (só a própria loja).
  final VoidCallback? onLinkToMap;

  const StoreProfileHeaderCard({
    super.key,
    required this.storeData,
    required this.isEditable,
    required this.showBackButton,
    required this.onStoreEdited,
    this.onMenuTap,
    this.onLinkToMap,
  });

  Future<void> _openEditStore(BuildContext context) async {
    final result = await Navigator.push<StoreProfileData>(
      context,
      MaterialPageRoute(builder: (_) => EditStoreProfileScreen(store: storeData)),
    );
    if (result != null) onStoreEdited(result);
  }

  void _message(BuildContext context) {
    final id = storeData.userId;
    if (id == null) return;
    openDirectMessage(
      context,
      userId: id,
      name: storeData.name,
      username: storeData.username,
      avatarUrl: storeData.avatarUrl,
      statusColor: AppColors.accentCyan,
      statusLabel: 'Store',
      favoriteGame: 'TCG',
    );
  }

  Widget _verificationCard() {
    final rejected = storeData.isRejected;
    final color = rejected ? AppColors.errorRed : AppColors.pokemonGold;
    final title = rejected
        ? 'Verification declined'
        : storeData.linkedToMap
            ? 'Waiting for verification'
            : 'Get your store verified';
    final body = rejected
        ? 'Check your store details and link it to Google Maps again.'
        : storeData.linkedToMap
            ? 'Your store is linked to Google Maps. It shows as verified once approved.'
            : 'Link your store to its Google Maps place so players find it and trust it.';
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(rejected ? Icons.error_outline_rounded : Icons.verified_outlined, color: color, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
          if (onLinkToMap != null && (!storeData.linkedToMap || rejected)) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 38,
              child: ElevatedButton.icon(
                onPressed: onLinkToMap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.map_outlined, size: 17),
                label: const Text('Link to Google Maps', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StoreProfileBanner(
          bannerUrl: storeData.bannerUrl,
          avatarUrl: storeData.avatarUrl,
          isEditable: isEditable,
          showBackButton: showBackButton,
          onMenuTap: onMenuTap,
          onAvatarTap: isEditable ? () => _openEditStore(context) : () {},
          onActionTap: isEditable ? () => _openEditStore(context) : () => _message(context),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      storeData.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (storeData.isVerified) ...[
                    const SizedBox(width: 6),
                    const Tooltip(
                      message: 'Verified store',
                      child: Icon(Icons.verified_rounded, color: AppColors.accentCyan, size: 18),
                    ),
                  ],
                ],
              ),
              if (storeData.username.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text('@${storeData.username}',
                    style: const TextStyle(color: AppColors.accentCyan, fontSize: 13, fontWeight: FontWeight.w600)),
              ],
              if (storeData.ratingCount > 0) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: AppColors.pokemonGold, size: 16),
                    const SizedBox(width: 3),
                    Text(
                      '${storeData.rating.toStringAsFixed(1)} · ${storeData.ratingCount} review${storeData.ratingCount == 1 ? '' : 's'}',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
              ],
              if (storeData.bio.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(storeData.bio,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5, height: 1.35)),
              ],
              if (isEditable && !storeData.isVerified && storeData.userId != null) _verificationCard(),
            ],
          ),
        ),
      ],
    );
  }
}
