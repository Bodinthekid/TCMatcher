// Anexos (imagem/link) de uma mensagem.
import 'package:flutter/material.dart';
import '../../../models/store/store_community_models.dart';
import '../../../theme/app_colors.dart';
import 'store_message_embed_card.dart';

class StoreMessageAttachments extends StatelessWidget {
  final CommunityMessage message;

  const StoreMessageAttachments({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (message.linkUrl != null) ...[
          const SizedBox(height: 6),
          Text(
            message.linkUrl!,
            style: const TextStyle(
              color: AppColors.accentCyan,
              fontSize: 12.5,
              decoration: TextDecoration.underline,
              decorationColor: AppColors.accentCyan,
            ),
          ),
        ],
        if (message.imageUrl != null) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              message.imageUrl!,
              height: 160,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                height: 120,
                color: AppColors.surfaceLight,
                alignment: Alignment.center,
                child: const Icon(Icons.image_outlined, color: AppColors.textMuted),
              ),
            ),
          ),
        ],
        if (message.embed != null) StoreMessageEmbedCard(embed: message.embed!),
      ],
    );
  }
}
