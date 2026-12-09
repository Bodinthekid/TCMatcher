import 'package:flutter/material.dart';
import '../../../models/player/connection_models.dart';
import '../../../models/player/player_profile_data.dart';
import 'profile_favorite_games.dart';
import 'profile_header_card.dart';
import 'profile_match_log_card.dart';

/// Corpo rolável do ecrã de perfil que liga o cabeçalho (`ProfileHeaderCard`),
/// os jogos favoritos e o histórico de partidas.
class ProfileScreenBody extends StatelessWidget {
  final String displayName;
  final String displayHandle;
  final String displayAvatarUrl;
  final String displayStatusLabel;
  final Color displayStatusColor;
  final String displayBio;
  final PlayerProfileData profileData;
  final Set<String>? mockFavoriteGameIds;
  final bool isEditable;
  final Future<void> Function() onRefresh;

  // Dados e callbacks vindos do fluxo de `Connections`.
  final int connectionsCount;
  final VoidCallback? onConnectionsTap;
  final VoidCallback? onConnect;
  final VoidCallback? onMessage;
  final ConnectionRelationStatus relationStatus;
  final bool isConnectionSubmitting;

  const ProfileScreenBody({
    super.key,
    required this.displayName,
    required this.displayHandle,
    required this.displayAvatarUrl,
    required this.displayStatusLabel,
    required this.displayStatusColor,
    required this.displayBio,
    required this.profileData,
    required this.mockFavoriteGameIds,
    required this.isEditable,
    required this.onRefresh,
    this.connectionsCount = 0,
    this.onConnectionsTap,
    this.onConnect,
    this.onMessage,
    this.relationStatus = ConnectionRelationStatus.none,
    this.isConnectionSubmitting = false,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cartão superior do perfil com contagem e ações de conexão.
              ProfileHeaderCard(
                name: displayName,
                handleAndLocation: displayHandle,
                avatarUrl: displayAvatarUrl,
                statusLabel: displayStatusLabel,
                statusColor: displayStatusColor,
                bio: displayBio,
                connectionsCount: connectionsCount,
                isEditable: isEditable,
                onProfileUpdated: onRefresh,
                onConnectionsTap: onConnectionsTap,
                onConnect: onConnect,
                onMessage: onMessage,
                relationStatus: relationStatus,
                isConnectionSubmitting: isConnectionSubmitting,
              ),
              const SizedBox(height: 22),
              // Jogos favoritos do jogador.
              ProfileFavoriteGames(
                isEditable: isEditable,
                gameIds: mockFavoriteGameIds,
              ),
              const SizedBox(height: 20),
              // Resumo de partidas e histórico.
              ProfileMatchLogCard(profileData: profileData),
            ],
          ),
        ),
      ),
    );
  }
}