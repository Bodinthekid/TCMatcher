// Converte o código de presença vindo da API (online / available / offline) no texto
// e na cor mostrados na interface.
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

class CommunityPresenceInfo {
  final String label;
  final Color color;

  const CommunityPresenceInfo({
    required this.label,
    required this.color,
  });
}

class CommunityPresenceResolver {
  const CommunityPresenceResolver._();

  static CommunityPresenceInfo resolveFromMap(Map<String, dynamic> rawMap) {
    final raw = (rawMap['presence_status_code'] ??
            rawMap['presence_status_name'] ??
            rawMap['status_label'] ??
            rawMap['status'] ??
            '')
        .toString()
        .trim()
        .toLowerCase();

    if (raw == '1' || raw == 'online') {
      return const CommunityPresenceInfo(
        label: 'Online',
        color: AppColors.statusOnline,
      );
    }
    if (raw == '2' ||
        raw == 'available_to_play' ||
        raw == 'available to play') {
      return const CommunityPresenceInfo(
        label: 'Available to Play',
        color: AppColors.statusAvailable,
      );
    }
    if (raw == '3' || raw == 'offline') {
      return const CommunityPresenceInfo(
        label: 'Offline',
        color: AppColors.statusOffline,
      );
    }

    return const CommunityPresenceInfo(
      label: 'Available to Play',
      color: AppColors.statusAvailable,
    );
  }
}