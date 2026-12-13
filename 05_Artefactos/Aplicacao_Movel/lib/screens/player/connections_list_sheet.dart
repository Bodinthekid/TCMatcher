// Folha (bottom sheet) com a lista de conexões de um jogador.
import 'package:flutter/material.dart';
import '../../models/player/connection_models.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/profile/connection_tile.dart';

void showConnectionsListSheet({
  required BuildContext context,
  required String title,
  required List<ConnectedPlayerItem> connections,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.35,
      maxChildSize: 0.88,
      builder: (_, scrollController) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                Text('${connections.length}', style: const TextStyle(color: AppColors.accentCyan, fontSize: 15, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          Expanded(
            child: connections.isEmpty
                ? const Center(
                    child: Text('No connections yet.', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                  )
                : ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: connections.length,
                    separatorBuilder: (_, _) => const Divider(color: Colors.white10, height: 1),
                    itemBuilder: (_, index) => ConnectedPlayerTile(player: connections[index]),
                  ),
          ),
        ],
      ),
    ),
  );
}