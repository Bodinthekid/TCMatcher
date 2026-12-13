// Modelo de uma notificação (título, texto, tipo de ação e data), convertido a partir
// da resposta de GET /api/notifications/me.
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

enum NotificationPeriod { lastWeek, lastMonth }

class NotificationItemModel {
  final String id;
  final String type;
  final String title;
  final String subtitle;
  final String timeLabel;
  final IconData icon;
  final Color accentColor;
  final NotificationPeriod period;
  final String? actionType;
  final int? referenceId;
  final bool isRead;

  const NotificationItemModel({
    required this.id,
    this.type = 'GENERAL',
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    required this.icon,
    required this.accentColor,
    required this.period,
    this.actionType,
    this.referenceId,
    this.isRead = true,
  });

  bool get isActionable =>
      referenceId != null &&
      (actionType == 'CONFIRM_MATCH' ||
          actionType == 'RATE_MATCH' ||
          actionType == 'MATCH_INVITE');

  factory NotificationItemModel.fromJson(
    Map<String, dynamic> json,
    NotificationPeriod period,
  ) {
    final type = (json['type'] ?? 'GENERAL').toString().toUpperCase();
    final style = _styleForType(type);
    final rawRef = json['reference_id'];
    final parsedRef =
        rawRef is int ? rawRef : int.tryParse(rawRef?.toString() ?? '');
    final rawAction = json['action_type']?.toString().trim().toUpperCase();

    return NotificationItemModel(
      id: (json['id'] ?? '').toString(),
      type: type,
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      timeLabel: _formatTime(json['created_at']?.toString()),
      icon: style.icon,
      accentColor: style.color,
      period: period,
      actionType: (rawAction == null || rawAction.isEmpty) ? null : rawAction,
      referenceId: parsedRef,
      isRead: json['is_read'] == 1 || json['is_read'] == true,
    );
  }

  static ({IconData icon, Color color}) _styleForType(String type) {
    return switch (type) {
      'CONNECTION' => (icon: Icons.people_outline_rounded, color: AppColors.accentCyan),
      'MATCH' => (icon: Icons.bolt_rounded, color: AppColors.winGreen),
      'TOURNAMENT' => (icon: Icons.emoji_events_outlined, color: AppColors.magicOrange),
      'REVIEW' => (icon: Icons.star_outline_rounded, color: AppColors.pokemonGold),
      _ => (icon: Icons.notifications_none_rounded, color: AppColors.primaryPurple),
    };
  }

  static String _formatTime(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return '';
    final dt = DateTime.tryParse(rawDate)?.toLocal();
    if (dt == null) return '';

    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes.clamp(1, 59)}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${(diff.inDays / 7).floor()}w';
  }
}
