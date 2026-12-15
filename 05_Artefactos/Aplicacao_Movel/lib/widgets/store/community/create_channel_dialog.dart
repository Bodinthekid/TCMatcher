// Diálogo para a loja criar um canal (o canal é criado no servidor pelo controller).
import 'package:flutter/material.dart';
import '../../../models/store/store_community_models.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/dialog_helpers.dart';

Future<CommunityChannel?> showCreateChannelDialog(BuildContext context) async {
  final nameCtrl = TextEditingController();
  final topicCtrl = TextEditingController();

  InputDecoration fieldDeco(String hint, {IconData? icon}) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textMuted),
        prefixIcon: icon == null ? null : Icon(icon, color: AppColors.accentCyan, size: 18),
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      );

  final created = await showDialog<CommunityChannel>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: AppColors.cardBorder)),
      title: const Text('Create Text Channel', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: nameCtrl, style: const TextStyle(color: Colors.white), decoration: fieldDeco('channel-name', icon: Icons.tag_rounded)),
          const SizedBox(height: 12),
          TextField(controller: topicCtrl, style: const TextStyle(color: Colors.white), decoration: fieldDeco('Topic (optional)')),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
        ElevatedButton(
          onPressed: () {
            final slug = nameCtrl.text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');
            if (slug.length < 2) return;
            if (slug.isEmpty) return;
            Navigator.pop(
              ctx,
              CommunityChannel(
                id: '${slug}_${DateTime.now().millisecondsSinceEpoch}',
                name: slug,
                topic: topicCtrl.text.trim().isEmpty ? 'Store community channel' : topicCtrl.text.trim(),
                category: 'Text Channels',
              ),
            );
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryPurple, foregroundColor: Colors.white),
          child: const Text('Create'),
        ),
      ],
    ),
  );

  // Só depois de o diálogo acabar de fechar (evita o erro _dependents.isEmpty)
  disposeAfterDialog([nameCtrl, topicCtrl]);
  return created;
}
