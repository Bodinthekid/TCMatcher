import 'package:flutter/material.dart';
import '../../models/player/edit_profile_result.dart';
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
      final parsed = favoriteGameIds.map(int.tryParse).toList();
      final favIds = parsed.contains(null) ? null : parsed.cast<int>();
      await PlayerService.updateMyProfile(
        name: name, username: username, bio: bioController.text.trim(),
        avatarUrl: avatarUrl, favoriteGameIds: favIds,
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
