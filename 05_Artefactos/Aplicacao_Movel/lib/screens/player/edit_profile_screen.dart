// Ecrã de edição do perfil do jogador (nome, @, bio, avatar, jogos favoritos).
// Grava com PUT /api/players/me/profile.
import 'package:flutter/material.dart';
import '../../controllers/player/edit_profile_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/profile/edit_profile_app_bar.dart';
import '../../widgets/player/profile/edit_profile_form_body.dart';
import '../../widgets/player/profile/profile_avatar_sheet.dart';

export '../../models/player/edit_profile_result.dart';

class EditProfileScreen extends StatefulWidget {
  final String initialName;
  final String initialUsername;
  final String initialBio;
  final String initialAvatarUrl;
  final Set<String> initialFavoriteGameIds;

  const EditProfileScreen({
    super.key,
    required this.initialName,
    required this.initialUsername,
    required this.initialBio,
    required this.initialAvatarUrl,
    required this.initialFavoriteGameIds,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final _controller = EditProfileController(
    initialName: widget.initialName,
    initialUsername: widget.initialUsername,
    initialBio: widget.initialBio,
    initialAvatarUrl: widget.initialAvatarUrl,
    initialFavoriteGameIds: widget.initialFavoriteGameIds,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showError(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  void _handleEditPicture() {
    if (_controller.isBusy) return;
    showProfileAvatarSheet(
      context: context,
      currentUrl: _controller.avatarUrl,
      onSelect: (url) async {
        if (url != '__PICK_GALLERY__') return _controller.setAvatarUrl(url);
        final err = await _controller.pickFromGalleryAndUpload();
        if (err != null && mounted) _showError(err);
      },
    );
  }

  Future<void> _handleSave() async {
    final outcome = await _controller.saveProfile();
    if (!mounted) return;
    if (outcome.error != null) _showError(outcome.error!);
    if (outcome.result != null) Navigator.pop(context, outcome.result);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _controller,
        builder: (_, _) => Scaffold(
          backgroundColor: AppColors.background,
          appBar: EditProfileAppBar(
            isBusy: _controller.isBusy,
            isSaving: _controller.isSaving,
            onClose: () => Navigator.pop(context),
            onSave: _handleSave,
          ),
          body: Stack(
            children: [
              EditProfileFormBody(
                avatarUrl: _controller.avatarUrl,
                nameController: _controller.nameController,
                usernameController: _controller.usernameController,
                bioController: _controller.bioController,
                favoriteGameIds: _controller.favoriteGameIds,
                onEditPicture: _handleEditPicture,
                onToggleGame: _controller.toggleFavoriteGame,
              ),
              if (_controller.isUploadingAvatar)
                const ColoredBox(
                  color: Colors.black54,
                  child: Center(child: CircularProgressIndicator(color: AppColors.accentCyan)),
                ),
            ],
          ),
        ),
      );
}
