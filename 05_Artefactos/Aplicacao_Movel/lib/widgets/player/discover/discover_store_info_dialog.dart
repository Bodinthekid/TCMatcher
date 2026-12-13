// Diálogo com as informações de uma loja tocada no mapa.
import 'package:flutter/material.dart';
import '../../../models/store/tcg_store_model.dart';
import '../../../theme/app_colors.dart';

void showDiscoverStoreDialog(BuildContext context, TcgStoreModel store) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(store.name, style: const TextStyle(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Morada: ${store.address}', style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          const Text(
            'Data fetched live from Google Maps',
            style: TextStyle(color: AppColors.accentCyan, fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Close', style: TextStyle(color: AppColors.accentCyan)),
        ),
      ],
    ),
  );
}
