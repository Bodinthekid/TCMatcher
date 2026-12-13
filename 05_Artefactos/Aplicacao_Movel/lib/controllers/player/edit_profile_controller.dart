import 'package:flutter/material.dart';
import '../../models/player/edit_profile_result.dart';
import '../../models/shared/favorite_game_option.dart';
import '../../services/shared/avatar_services.dart';
import '../../services/player/player_service.dart';

class EditProfileController extends ChangeNotifier {
  final TextEditingController nameController;
  final TextEditingController usernameController;
  final TextEditingController bioController;
  String avatarUrl;
  final Set<String> favoriteGameIds;
  bool isSaving = false;
  bool isUploadingAvatar = false;

  bool get isBusy => isSaving || isUploadingAvatar;

  EditProfileController({
    required String initialName,
    required String initialUsername,
    required String initialBio,
    required String initialAvatarUrl,
    required Set<String> initialFavoriteGameIds,
  })  : nameController = TextEditingController(text: initialName),
        usernameController = TextEditingController(text: initialUsername.replaceFirst('@', '')),
        bioController = TextEditingController(text: initialBio),
        avatarUrl = initialAvatarUrl,
        favoriteGameIds = {...initialFavoriteGameIds};

  void toggleFavoriteGame(String gameId) {
    favoriteGameIds.contains(gameId) ? favoriteGameIds.remove(gameId) : favoriteGameIds.add(gameId);
    notifyListeners();
  }

  /// Caminho relativo devolvido pelo servidor no último upload (o que se grava).
  String? _uploadedAvatarPath;

  void setAvatarUrl(String url) {
    avatarUrl = url;
    notifyListeners();
  }

  Future<String?> pickFromGalleryAndUpload() async {
    if (isBusy) return null;
    try {
      final imageFile = await AvatarService.pickAndCropAvatar();
      if (imageFile == null) return null;
      avatarUrl = imageFile.path;
      isUploadingAvatar = true;
      notifyListeners();
      final uploadedUrl = await AvatarService.uploadAvatar(imageFile);
      _uploadedAvatarPath = uploadedUrl;
      avatarUrl = AvatarService.resolveAvatarUrl(uploadedUrl) ?? uploadedUrl;
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isUploadingAvatar = false;
      notifyListeners();
    }
  }

  Future<({EditProfileResult? result, String? error})> saveProfile() async {
    if (isBusy) return (result: null, error: null);
    final name = nameController.text.trim();
    final username = usernameController.text.trim().replaceAll(' ', '').replaceFirst('@', '');
    if (name.isEmpty || username.isEmpty) {
      return (result: null, error: 'Name and username cannot be empty.');
    }

    isSaving = true;
    notifyListeners();
    try {
      // Os ids do app ('magic', 'pokemon'...) são convertidos nos ids
      // numéricos de `tcg_games`, que é o que o backend espera.
      final favIds = favoriteGameApiIds(favoriteGameIds);
      await PlayerService.updateMyProfile(
        name: name, username: username, bio: bioController.text.trim(),
        // Só envia a foto se foi trocada agora (e como caminho relativo do servidor).
        avatarUrl: _uploadedAvatarPath, favoriteGameIds: favIds,
      );
      return (
        result: EditProfileResult(
          name: name, username: username, bio: bioController.text.trim(),
          avatarUrl: avatarUrl, favoriteGameIds: {...favoriteGameIds},
        ),
        error: null,
      );
    } catch (e) {
      isSaving = false;
      notifyListeners();
      return (result: null, error: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    usernameController.dispose();
    bioController.dispose();
    super.dispose();
  }
}
