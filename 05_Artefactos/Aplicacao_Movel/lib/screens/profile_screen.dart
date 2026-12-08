import 'package:flutter/material.dart';
import '../data/mock_player_profiles.dart';
import '../services/auth_services.dart';
import '../services/player_service.dart';
import '../theme/app_colors.dart';
import '../widgets/profile/profile_favorite_games.dart';
import '../widgets/profile/profile_header_card.dart';
import '../widgets/profile/profile_match_log_card.dart';
import '../widgets/profile/profile_menu_drawer.dart';

/// Ecrã de perfil do jogador.
/// Pode funcionar tanto como o perfil do utilizador autenticado (`showBackButton = false`)
/// como na visualização de perfil de outro jogador (`showBackButton = true`).
class ProfileScreen extends StatefulWidget {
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
    this.avatarUrl = '',
    this.statusLabel = 'Available to Play',
    this.statusColor = AppColors.statusAvailable,
    this.bio =
        'Competitive Standard player & casual Commander enthusiast. Always down for local matches!',
    this.showBackButton = false,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _username;
  String? _remoteName;
  String? _remoteAvatarUrl;
  String? _remoteBio;
  bool? _remoteIsVisible;
  bool _isLoadingProfile = false;

  @override
  void initState() {
    super.initState();
    if (!widget.showBackButton) {
      _loadMyProfile();
    }
  }

  Future<void> _loadMyProfile() async {
    if (_isLoadingProfile) return;
    setState(() => _isLoadingProfile = true);

    try {
      final profile = await PlayerService.getMyProfile();
      if (!mounted) return;

      final rawUsername = profile['username']?.toString().trim();
      final rawAvatar = profile['avatar_url']?.toString().trim();

      setState(() {
        _username = (rawUsername != null && rawUsername.isNotEmpty)
            ? rawUsername
            : null;
        _remoteName = profile['name']?.toString();
        _remoteAvatarUrl =
            (rawAvatar != null && rawAvatar.isNotEmpty) ? rawAvatar : null;
        _remoteBio = profile['bio']?.toString();
        if (profile['is_visible'] is bool) {
          _remoteIsVisible = profile['is_visible'] as bool;
        }
      });
    } catch (_) {
      // Mantém os valores locais/fallback caso a rede falhe neste momento
    } finally {
      if (mounted) {
        setState(() => _isLoadingProfile = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mockProfile =
        widget.showBackButton ? MockPlayerProfiles.byName(widget.name) : null;

    final displayName = mockProfile?.name ??
        (!widget.showBackButton &&
                _remoteName != null &&
                _remoteName!.trim().isNotEmpty
            ? _remoteName!.trim()
            : null) ??
        widget.name ??
        AuthService.currentUserName ??
        'Player';

    final cleanUsername = _username?.trim().replaceAll('@', '').toLowerCase();
    final fallbackHandle = widget.handleAndLocation ??
        '@${displayName.toLowerCase().replaceAll(' ', '')}';

    final displayHandle = mockProfile != null
        ? '@${mockProfile.username}'
        : (!widget.showBackButton &&
                cleanUsername != null &&
                cleanUsername.isNotEmpty)
            ? '@$cleanUsername'
            : fallbackHandle;

    // Sem foto se não existir URL válido (vazio -> mostra iniciais no avatar)
    final displayAvatarUrl = mockProfile?.avatarUrl.trim().isNotEmpty == true
        ? mockProfile!.avatarUrl.trim()
        : (!widget.showBackButton &&
                _remoteAvatarUrl != null &&
                _remoteAvatarUrl!.trim().isNotEmpty
            ? _remoteAvatarUrl!.trim()
            : widget.avatarUrl.trim());

    final displayBio = mockProfile?.bio ??
        (!widget.showBackButton && _remoteBio != null
            ? _remoteBio!
            : widget.bio);

    final isVisible = _remoteIsVisible ?? true;
    final displayStatusLabel = widget.showBackButton
        ? widget.statusLabel
        : (isVisible ? 'Available to Play' : 'Offline');
    final displayStatusColor = widget.showBackButton
        ? widget.statusColor
        : (isVisible ? AppColors.statusAvailable : Colors.grey);

    final profileData = mockProfile ?? MockPlayerProfiles.currentUserFallback;

    return Scaffold(
      backgroundColor: AppColors.background,
      endDrawer: widget.showBackButton ? null : const ProfileMenuDrawer(),
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        automaticallyImplyLeading: widget.showBackButton,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (!widget.showBackButton)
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
        child: RefreshIndicator(
          onRefresh: widget.showBackButton ? () async {} : _loadMyProfile,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProfileHeaderCard(
                  name: displayName,
                  handleAndLocation: displayHandle,
                  avatarUrl: displayAvatarUrl,
                  statusLabel: displayStatusLabel,
                  statusColor: displayStatusColor,
                  bio: displayBio,
                  followers: profileData.followers,
                  following: profileData.following,
                  isEditable: !widget.showBackButton,
                  onProfileUpdated: _loadMyProfile,
                ),
                const SizedBox(height: 22),
                ProfileFavoriteGames(
                  isEditable: !widget.showBackButton,
                  gameIds: mockProfile?.favoriteGameIds,
                ),
                const SizedBox(height: 20),
                ProfileMatchLogCard(profileData: profileData),
              ],
            ),
          ),
        ),
      ),
    );
  }
}