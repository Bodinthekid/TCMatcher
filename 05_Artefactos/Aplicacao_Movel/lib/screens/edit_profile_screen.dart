import 'package:flutter/material.dart';
import '../models/edit_profile_result.dart';
import '../services/avatar_services.dart';
import '../services/player_service.dart';
import '../theme/app_colors.dart';
import '../widgets/profile/edit_profile_form_body.dart';
import '../widgets/profile/profile_avatar_sheet.dart';

export '../models/edit_profile_result.dart';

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
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _bioController;
  late String _avatarUrl;
  late Set<String> _favoriteGameIds;

  // Impede cliques repetidos em "Done" ou no avatar enquanto o pedido está a decorrer
  bool _isSaving = false;
  bool _isUploadingAvatar = false;

  bool get _isBusy => _isSaving || _isUploadingAvatar;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _usernameController = TextEditingController(
      text: widget.initialUsername.replaceFirst('@', ''),
    );
    _bioController = TextEditingController(text: widget.initialBio);
    _avatarUrl = widget.initialAvatarUrl;
    _favoriteGameIds = {...widget.initialFavoriteGameIds};
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _toggleFavoriteGame(String gameId) {
    setState(() {
      if (_favoriteGameIds.contains(gameId)) {
        _favoriteGameIds.remove(gameId);
      } else {
        _favoriteGameIds.add(gameId);
      }
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// Abre a galeria, aplica o recorte quadrado (1:1) e envia a imagem recortada para o backend.
  Future<void> _pickFromGalleryAndUpload() async {
    if (_isBusy) return;

    try {
      final imageFile = await AvatarService.pickAndCropAvatar();
      if (imageFile == null || !mounted) return;

      // Mostra logo o preview local recortado antes mesmo de terminar o upload
      setState(() {
        _avatarUrl = imageFile.path;
        _isUploadingAvatar = true;
      });

      final uploadedAvatarUrl = await AvatarService.uploadAvatar(imageFile);
      if (!mounted) return;

      final resolvedUrl =
          AvatarService.resolveAvatarUrl(uploadedAvatarUrl) ?? uploadedAvatarUrl;

      setState(() {
        _avatarUrl = resolvedUrl;
      });
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
      }
    }
  }

  /// Abre a folha de edição da foto de perfil (incluindo upload direto da galeria).
  void _handleEditPicture() {
    if (_isBusy) return;

    showProfileAvatarSheet(
      context: context,
      currentUrl: _avatarUrl,
      onSelect: (url) {
        if (url == '__PICK_GALLERY__') {
          _pickFromGalleryAndUpload();
          return;
        }
        setState(() => _avatarUrl = url);
      },
    );
  }

  /// Converte os IDs da UI (String) nos IDs numéricos esperados pelo backend.
  /// Devolve `null` se algum ID não for numérico, para nunca enviar uma lista
  /// incompleta (que apagaria jogos favoritos na base de dados).
  List<int>? _favoriteGameIdsForBackend() {
    final parsed = _favoriteGameIds.map(int.tryParse).toList();
    if (parsed.contains(null)) return null;
    return parsed.cast<int>();
  }

  Future<void> _saveProfile() async {
    if (_isBusy) return;

    final name = _nameController.text.trim();
    final username = _usernameController.text
        .trim()
        .replaceAll(' ', '')
        .replaceFirst('@', '');

    if (name.isEmpty || username.isEmpty) {
      _showError('Name and username cannot be empty.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      await PlayerService.updateMyProfile(
        name: name,
        username: username,
        bio: _bioController.text.trim(),
        avatarUrl: _avatarUrl,
        favoriteGameIds: _favoriteGameIdsForBackend(),
      );
      if (!mounted) return;

      // Só fecha o ecrã depois de o backend confirmar a gravação
      Navigator.pop(
        context,
        EditProfileResult(
          name: name,
          username: username,
          bio: _bioController.text.trim(),
          avatarUrl: _avatarUrl,
          favoriteGameIds: {..._favoriteGameIds},
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showError(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white),
          onPressed: _isBusy ? null : () => Navigator.pop(context),
        ),
        title: const Text(
          'Edit profile',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isBusy ? null : _saveProfile,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.accentCyan,
                    ),
                  )
                : const Text(
                    'Done',
                    style: TextStyle(
                      color: AppColors.accentCyan,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ],
      ),
      body: Stack(
        children: [
          EditProfileFormBody(
            avatarUrl: _avatarUrl,
            nameController: _nameController,
            usernameController: _usernameController,
            bioController: _bioController,
            favoriteGameIds: _favoriteGameIds,
            onEditPicture: _handleEditPicture,
            onToggleGame: _toggleFavoriteGame,
          ),
          if (_isUploadingAvatar)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(
                  color: AppColors.accentCyan,
                ),
              ),
            ),
        ],
      ),
    );
  }
}