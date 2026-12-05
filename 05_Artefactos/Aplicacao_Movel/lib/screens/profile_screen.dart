import 'package:flutter/material.dart';
import '../data/mock_player_profiles.dart';
import '../services/auth_services.dart';
import '../theme/app_colors.dart';
import '../widgets/profile/profile_favorite_games.dart';
import '../widgets/profile/profile_header_card.dart';
import '../widgets/profile/profile_match_log_card.dart';
import '../widgets/profile/profile_menu_drawer.dart';

/// Ecrã de perfil do jogador.
/// Pode funcionar tanto como o perfil do utilizador autenticado (`showBackButton = false`)
/// como na visualização de perfil de outro jogador (`showBackButton = true`).
class ProfileScreen extends StatelessWidget {
  final String? name;
  final String? handleAndLocation;
  final String avatarUrl;
  final String statusLabel;
  final Color statusColor;
  final String bio;

  /// Quando `true`, indica que estamos a ver o perfil de outro utilizador:
  /// mostra botão de voltar, esconde o menu lateral e desativa a edição.
  final bool showBackButton;

  const ProfileScreen({
    super.key,
    this.name,
    this.handleAndLocation,
    this.avatarUrl = 'https://i.pravatar.cc/150?img=47',
    this.statusLabel = 'Available to Play',
    this.statusColor = AppColors.statusAvailable,
    this.bio =
        'Competitive Standard player & casual Commander enthusiast. Always down for local matches!',
    this.showBackButton = false,
  });

  @override
  Widget build(BuildContext context) {
    // Só carrega dados mockados de outro jogador quando `showBackButton` está ativo.
    final mockProfile = showBackButton ? MockPlayerProfiles.byName(name) : null;

    // Prioridade para o nome: perfil mockado -> parâmetro recebido -> utilizador autenticado -> fallback.
    final displayName =
        mockProfile?.name ?? name ?? AuthService.currentUserName ?? 'Player';

    // Gera um @handle simples a partir do nome caso não tenha sido passado explicitamente.
    final cleanHandle = displayName.toLowerCase().replaceAll(' ', '');
    final displayHandle = mockProfile != null
        ? '@${mockProfile.username}'
        : handleAndLocation ?? '@$cleanHandle';

    // Dados complementares (seguidores, histórico de partidas, etc.).
    final profileData = mockProfile ?? MockPlayerProfiles.currentUserFallback;

    return Scaffold(
      backgroundColor: AppColors.background,
      // Drawer lateral com opções do perfil (ex.: definições / log out) apenas no perfil próprio.
      endDrawer: showBackButton ? null : const ProfileMenuDrawer(),
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        automaticallyImplyLeading: showBackButton,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (!showBackButton)
            // Usa um `Builder` separado para obter o `context` abaixo do `Scaffold` ao abrir o `endDrawer`.
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(
                  Icons.menu_rounded,
                  color: Colors.white,
                  size: 28,
                ),
                onPressed: () => Scaffold.of(ctx).openEndDrawer(),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cartão principal com avatar, estado, bio, seguidores e opção de editar.
              ProfileHeaderCard(
                name: displayName,
                handleAndLocation: displayHandle,
                avatarUrl: mockProfile?.avatarUrl ?? avatarUrl,
                statusLabel: mockProfile?.statusLabel ?? statusLabel,
                statusColor: mockProfile?.statusColor ?? statusColor,
                bio: mockProfile?.bio ?? bio,
                followers: profileData.followers,
                following: profileData.following,
                isEditable: !showBackButton,
              ),
              const SizedBox(height: 22),

              // Jogos de TCG favoritos do jogador.
              ProfileFavoriteGames(
                isEditable: !showBackButton,
                gameIds: mockProfile?.favoriteGameIds,
              ),
              const SizedBox(height: 20),

              // Histórico e taxa de vitórias recentes.
              ProfileMatchLogCard(profileData: profileData),
            ],
          ),
        ),
      ),
    );
  }
}