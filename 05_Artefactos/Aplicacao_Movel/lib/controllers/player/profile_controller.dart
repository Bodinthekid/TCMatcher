// Monta os dados do ecrã de perfil do jogador (nome, @, avatar, bio, estatísticas).
// Usa os dados do servidor (GET /api/players/me/profile); os perfis fictícios só
// servem de reserva quando ainda não há dados.
import 'package:flutter/material.dart';
import '../../data/player/mock_player_profiles.dart';
import '../../models/player/player_profile_data.dart';
import '../../services/shared/auth_services.dart';
import '../../services/player/player_service.dart';
import '../../theme/app_colors.dart';

class ProfileController extends ChangeNotifier {
  String? username;
  String? remoteName;
  String? remoteAvatarUrl;
  String? remoteBio;
  bool? remoteIsVisible;
  bool isLoadingProfile = false;

  Future<void> loadMyProfile() async {
    if (isLoadingProfile) return;
    isLoadingProfile = true;
    notifyListeners();

    try {
      final profile = await PlayerService.getMyProfile();
      final rawUsername = profile['username']?.toString().trim();
      final rawAvatar = profile['avatar_url']?.toString().trim();
      username = (rawUsername != null && rawUsername.isNotEmpty) ? rawUsername : null;
      remoteName = profile['name']?.toString();
      remoteAvatarUrl = (rawAvatar != null && rawAvatar.isNotEmpty) ? rawAvatar : null;
      remoteBio = profile['bio']?.toString();
      if (profile['is_visible'] is bool) remoteIsVisible = profile['is_visible'] as bool;
    } catch (_) {
    } finally {
      isLoadingProfile = false;
      notifyListeners();
    }
  }

  ({
    String displayName,
    String displayHandle,
    String displayAvatarUrl,
    String displayBio,
    String displayStatusLabel,
    Color displayStatusColor,
    PlayerProfileData profileData,
    PlayerProfileData? mockProfile,
  }) resolveViewData({
    required bool showBackButton,
    required String? name,
    required String? handleAndLocation,
    required String avatarUrl,
    required String statusLabel,
    required Color statusColor,
    required String bio,
  }) {
    final mockProfile = showBackButton ? MockPlayerProfiles.byName(name) : null;
    final displayName = mockProfile?.name ??
        (!showBackButton && remoteName != null && remoteName!.trim().isNotEmpty
            ? remoteName!.trim()
            : null) ??
        name ??
        AuthService.currentUserName ??
        'Player';

    final cleanUsername = username?.trim().replaceAll('@', '').toLowerCase();
    final fallbackHandle = handleAndLocation ?? '@${displayName.toLowerCase().replaceAll(' ', '')}';
    final displayHandle = mockProfile != null
        ? '@${mockProfile.username}'
        : (!showBackButton && cleanUsername != null && cleanUsername.isNotEmpty)
            ? '@$cleanUsername'
            : fallbackHandle;

    final displayAvatarUrl = mockProfile?.avatarUrl.trim().isNotEmpty == true
        ? mockProfile!.avatarUrl.trim()
        : (!showBackButton && remoteAvatarUrl != null && remoteAvatarUrl!.trim().isNotEmpty
            ? remoteAvatarUrl!.trim()
            : avatarUrl.trim());

    final displayBio = mockProfile?.bio ?? (!showBackButton && remoteBio != null ? remoteBio! : bio);
    final isVisible = remoteIsVisible ?? true;
    final displayStatusLabel = showBackButton ? statusLabel : (isVisible ? 'Available to Play' : 'Offline');
    final displayStatusColor = showBackButton ? statusColor : (isVisible ? AppColors.statusAvailable : Colors.grey);

    return (
      displayName: displayName,
      displayHandle: displayHandle,
      displayAvatarUrl: displayAvatarUrl,
      displayBio: displayBio,
      displayStatusLabel: displayStatusLabel,
      displayStatusColor: displayStatusColor,
      profileData: mockProfile ?? MockPlayerProfiles.currentUserFallback,
      mockProfile: mockProfile,
    );
  }
}
