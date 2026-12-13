// Linha de um evento numa lista.
import 'package:flutter/material.dart';
import '../../player/discover/discover_featured_event_card.dart';

class EventListItem extends StatelessWidget {
  final dynamic tournament;
  final VoidCallback onTap;

  const EventListItem({
    super.key,
    required this.tournament,
    required this.onTap,
  });

  int _parseInt(dynamic value, {required int fallback}) {
    if (value is int) return value;
    if (value == null) return fallback;
    return int.tryParse(value.toString()) ?? fallback;
  }

  String _formatSlotsLeft() {
    if (tournament is! Map) return '8 slots left';

    final maxSlots = _parseInt(tournament['max_slots'], fallback: 8);
    final registeredCount = _parseInt(
      tournament['registered_count'] ?? tournament['participants_count'],
      fallback: 0,
    );

    final remainingSlots =
        (maxSlots - registeredCount) < 0 ? 0 : (maxSlots - registeredCount);

    if (remainingSlots == 0) {
      return 'Full ($registeredCount/$maxSlots)';
    }
    if (remainingSlots == 1) {
      return '1 slot left ($registeredCount/$maxSlots)';
    }
    return '$remainingSlots slots left ($registeredCount/$maxSlots)';
  }

  String _formatDateLabel(bool isPrivate) {
    final rawStartTime = tournament['start_time'];
    if (rawStartTime == null) {
      return isPrivate ? 'PRIVATE' : 'TODAY';
    }

    try {
      final dt = DateTime.parse(rawStartTime.toString()).toLocal();
      final formatted = '${dt.day.toString().padLeft(2, '0')}/'
          '${dt.month.toString().padLeft(2, '0')}'
          ' • '
          '${dt.hour.toString().padLeft(2, '0')}:'
          '${dt.minute.toString().padLeft(2, '0')}';

      return isPrivate ? '$formatted (PRIVATE)' : formatted;
    } catch (_) {
      return isPrivate ? 'PRIVATE' : 'TODAY';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPrivate = tournament['is_private'] == 1;
    final gameName = (tournament['game_name'] ?? 'TCG').toString();
    final organizerName =
        (tournament['organizer_name'] ?? 'Unknown Creator').toString();
    final location = isPrivate
        ? 'Private Location (Invite Only)'
        : (tournament['location_name'] ?? 'Location not specified').toString();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: onTap,
        child: DiscoverFeaturedEventCard(
          tag: '${gameName.toUpperCase()} • ${_formatDateLabel(isPrivate)}',
          title: (tournament['title'] ?? 'Tournament').toString(),
          storeDetails: 'By $organizerName\n$location',
          seatsLeft: _formatSlotsLeft(),
          gameId: tournament['game_id'],
        ),
      ),
    );
  }
}