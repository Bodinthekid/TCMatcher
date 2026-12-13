// Lógica do cabeçalho do perfil (avatar, estado de presença e ações), incluindo a
// conversão do URL do avatar para um URL completo do servidor.
import 'package:flutter/material.dart';
import '../../models/player/edit_profile_result.dart';
import '../../services/shared/avatar_services.dart';
import '../../widgets/player/profile/profile_favorite_games.dart';
import '../../widgets/player/profile/profile_status_sheet.dart';

class ProfileHeaderController extends ChangeNotifier {
  static String savedAvatar = '';
  static StatusOption savedStatus = kStatusOptions[1];

  String name;
  String handle;
  String bio;
  String avatar;
  final bool isEditable;

  ProfileHeaderController({
    required this.name,
    required String handleAndLocation,
    required String avatarUrl,
    required this.bio,
    required this.isEditable,
  })  : handle = handleAndLocation.split(' · ').first,
        avatar = normalizeAvatar(avatarUrl) {
    if (isEditable) savedAvatar = avatar;
  }

  static String normalizeAvatar(String rawAvatar) {
    final clean = rawAvatar.trim();
    return clean.isEmpty ? '' : (AvatarService.resolveAvatarUrl(clean) ?? clean);
  }

  void syncFromProps({
    required String newName,
    required String newHandleAndLocation,
    required String newBio,
    required String newAvatarUrl,
  }) {
    bool changed = false;
    if (name != newName) {
      name = newName;
      changed = true;
    }
    final parsedHandle = newHandleAndLocation.split(' · ').first;
    if (handle != parsedHandle) {
      handle = parsedHandle;
      changed = true;
    }
    if (bio != newBio) {
      bio = newBio;
      changed = true;
    }
    final normalized = normalizeAvatar(newAvatarUrl);
    if (avatar != normalized) {
      avatar = normalized;
      if (isEditable) savedAvatar = avatar;
      changed = true;
    }
    if (changed) notifyListeners();
  }

  void selectStatus(StatusOption opt) {
    savedStatus = opt;
    notifyListeners();
  }

  void applyEditResult(EditProfileResult result) {
    final resolved = normalizeAvatar(result.avatarUrl);
    ProfileFavoriteGames.selectedGameIds.value = {...result.favoriteGameIds};
    name = result.name;
    handle = '@${result.username}';
    bio = result.bio;
    avatar = resolved;
    savedAvatar = resolved;
    notifyListeners();
  }
}
