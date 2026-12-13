import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

/// Folha para avaliar uma loja (0–5 estrelas + comentário opcional).
/// Devolve (stars, comment) ou null se fechar.
Future<({int stars, String comment})?> showRateStoreSheet({
  required BuildContext context,
  required String storeName,
  int initialStars = 5,
  String initialComment = '',
}) {
  return showModalBottomSheet<({int stars, String comment})>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _RateStoreSheet(
      storeName: storeName,
      initialStars: initialStars,
      initialComment: initialComment,
    ),
  );
}

class _RateStoreSheet extends StatefulWidget {
  final String storeName;
  final int initialStars;
  final String initialComment;

  const _RateStoreSheet({
    required this.storeName,
    required this.initialStars,
    required this.initialComment,
  });

  @override
  State<_RateStoreSheet> createState() => _RateStoreSheetState();
}

class _RateStoreSheetState extends State<_RateStoreSheet> {
  late int _stars = widget.initialStars;
  late final _comment = TextEditingController(text: widget.initialComment);

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.cardBorder),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Rate this store',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                  ),
                ],
              ),
              Text(
                '${widget.storeName} · How was the tournament experience?',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 1; i <= 5; i++)
                      IconButton(
                        onPressed: () => setState(() => _stars = _stars == i ? 0 : i),
                        icon: Icon(
                          i <= _stars ? Icons.star_rounded : Icons.star_border_rounded,
                          color: AppColors.pokemonGold,
                          size: 36,
                        ),
                      ),
                  ],
                ),
              ),
              Center(
                child: Text('$_stars/5',
                    style: const TextStyle(color: AppColors.pokemonGold, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _comment,
                maxLines: 3,
                maxLength: 300,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Organization, venue, atmosphere... (optional)',
                  hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                  counterStyle: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                  filled: true,
                  fillColor: AppColors.background,
                  border: border,
                  enabledBorder: border,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, (stars: _stars, comment: _comment.text.trim())),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Submit review', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
