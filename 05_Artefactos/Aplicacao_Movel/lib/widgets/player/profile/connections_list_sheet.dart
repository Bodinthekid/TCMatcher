import 'package:flutter/material.dart';
import '../../../controllers/player/connection_controller.dart';
import '../../../models/player/connection_models.dart';
import '../../../screens/player/profile_screen.dart';
import '../../../services/shared/avatar_services.dart';
import '../../../theme/app_colors.dart';

/// Abre uma bottom sheet com a lista de jogadores conectados (`ConnectedPlayerItem`)
/// e, opcionalmente, os pedidos pendentes recebidos no perfil próprio.
void showConnectionsListSheet({
  required BuildContext context,
  required String title,
  required List<ConnectedPlayerItem> connections,
  List<PendingConnectionRequestItem> pendingRequests = const [],
  ConnectionController? controller,
  bool showPendingSection = false,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          // Usa a lista atualizada do controlador se existir; caso contrário, usa a passada.
          final activeConnections = controller?.connections ?? connections;
          final activePending = controller?.pendingRequests ?? pendingRequests;

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.62,
            minChildSize: 0.35,
            maxChildSize: 0.88,
            builder: (_, scrollController) {
              return Column(
                children: [
                  const SizedBox(height: 10),
                  // Pega visual superior para arrastar ou fechar a sheet.
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  // Cabeçalho com título e contagem de conexões.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${activeConnections.length}',
                          style: const TextStyle(
                            color: AppColors.accentCyan,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: Colors.white12, height: 1),
                  // Conteúdo principal rolável.
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      children: [
                        // Secção de pedidos pendentes (apenas no perfil próprio quando existirem).
                        if (showPendingSection && activePending.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                            child: Text(
                              'Pending Requests (${activePending.length})',
                              style: const TextStyle(
                                color: AppColors.accentCyan,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          ...activePending.map((req) {
                            final resolvedAvatar =
                                AvatarService.resolveAvatarUrl(req.avatarUrl);

                            return ListTile(
                              leading: CircleAvatar(
                                radius: 20,
                                backgroundColor: const Color(0xFF282254),
                                backgroundImage: resolvedAvatar != null
                                    ? NetworkImage(resolvedAvatar)
                                    : null,
                                child: resolvedAvatar == null
                                    ? const Icon(
                                        Icons.person,
                                        color: Colors.white70,
                                      )
                                    : null,
                              ),
                              title: Text(
                                req.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14.5,
                                ),
                              ),
                              subtitle: Text(
                                '@${req.username}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12.5,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Aceita o pedido de conexão.
                                  IconButton(
                                    icon: const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.accentCyan,
                                    ),
                                    onPressed: controller == null
                                        ? null
                                        : () async {
                                            await controller.respondToRequest(
                                              req.connectionId,
                                              accept: true,
                                            );
                                            if (sheetContext.mounted) {
                                              setSheetState(() {});
                                            }
                                          },
                                  ),
                                  // Recusa o pedido de conexão.
                                  IconButton(
                                    icon: const Icon(
                                      Icons.cancel_rounded,
                                      color: Colors.white54,
                                    ),
                                    onPressed: controller == null
                                        ? null
                                        : () async {
                                            await controller.respondToRequest(
                                              req.connectionId,
                                              accept: false,
                                            );
                                            if (sheetContext.mounted) {
                                              setSheetState(() {});
                                            }
                                          },
                                  ),
                                ],
                              ),
                            );
                          }),
                          const Divider(color: Colors.white12, height: 16),
                        ],

                        // Lista de conexões aceites.
                        if (activeConnections.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: Text(
                                'Ainda sem conexões.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          )
                        else
                          ...activeConnections.map((player) {
                            final resolvedAvatar =
                                AvatarService.resolveAvatarUrl(player.avatarUrl);

                            return Column(
                              children: [
                                ListTile(
                                  leading: CircleAvatar(
                                    radius: 22,
                                    backgroundColor: const Color(0xFF282254),
                                    backgroundImage: resolvedAvatar != null
                                        ? NetworkImage(resolvedAvatar)
                                        : null,
                                    child: resolvedAvatar == null
                                        ? const Icon(
                                            Icons.person,
                                            color: Colors.white70,
                                          )
                                        : null,
                                  ),
                                  title: Text(
                                    player.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '@${player.username}',
                                    style: const TextStyle(
                                      color: AppColors.accentCyan,
                                      fontSize: 13,
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Colors.white54,
                                  ),
                                  // Fecha a sheet e abre o perfil do jogador selecionado.
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ProfileScreen(
                                          userId: player.userId,
                                          name: player.name,
                                          handleAndLocation:
                                              '@${player.username}',
                                          avatarUrl: resolvedAvatar ?? '',
                                          bio: player.bio,
                                          showBackButton: true,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const Divider(color: Colors.white10, height: 1),
                              ],
                            );
                          }),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );
}