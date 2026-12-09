import 'package:flutter/material.dart';
import '../../../models/player/connection_models.dart';
import '../../../screens/player/profile_screen.dart';
import '../../../services/shared/avatar_services.dart';
import '../../../theme/app_colors.dart';

/// Abre uma bottom sheet expansível com todos os jogadores conectados
/// ao utilizador e permite tocar num jogador para abrir o respetivo perfil.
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
    builder: (ctx) {
      return DraggableScrollableSheet(
        expand: false,
        // Altura inicial de 60% do ecrã, podendo arrastar até 88%.
        initialChildSize: 0.6,
        minChildSize: 0.35,
        maxChildSize: 0.88,
        builder: (_, scrollController) {
          return Column(
            children: [
              const SizedBox(height: 10),
              // Indicador visual no topo para arrastar/fechar a sheet.
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Cabeçalho com o título e o total de conexões exibidas.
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
                      '${connections.length}',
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
              // Corpo da lista: estado vazio ou lista de jogadores conectados.
              Expanded(
                child: connections.isEmpty
                    ? const Center(
                        child: Text(
                          'Ainda sem conexões.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: connections.length,
                        separatorBuilder: (_, __) =>
                            const Divider(color: Colors.white10, height: 1),
                        itemBuilder: (_, index) {
                          final player = connections[index];
                          // Resolve URLs relativos/locais de avatar antes de carregar na rede.
                          final resolvedAvatar =
                              AvatarService.resolveAvatarUrl(player.avatarUrl);

                          return ListTile(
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
                                    name: player.name,
                                    handleAndLocation: '@${player.username}',
                                    avatarUrl: resolvedAvatar ?? '',
                                    bio: player.bio,
                                    showBackButton: true,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      );
    },
  );
}