import 'package:flutter/material.dart';
import '../../services/shared/avatar_services.dart';
import '../../utils/game_visuals.dart';
import '../player/player_profile_data.dart';

/// Torneio mostrado no perfil da loja.
class StoreTournamentData {
  final int? id;
  final String title;
  final String game;
  final String date;
  final String fee;
  final String spots;
  final Color color;
  final int? gameId;
  final DateTime? startTime;
  final bool isOfficial;
  final bool isFinished;
  final bool isPrivate;

  const StoreTournamentData({
    this.id,
    required this.title,
    required this.game,
    required this.date,
    required this.fee,
    required this.spots,
    required this.color,
    this.gameId,
    this.startTime,
    this.isOfficial = false,
    this.isFinished = false,
    this.isPrivate = false,
  });

  bool get isUpcoming => !isFinished && (startTime?.isAfter(DateTime.now()) ?? true);

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  factory StoreTournamentData.fromApiJson(Map<String, dynamic> j) {
    final gameId = (j['game_id'] as num?)?.toInt() ?? 0;
    final start = DateTime.tryParse('${j['start_time'] ?? ''}')?.toLocal();
    final fee = (j['entry_fee'] as num?)?.toDouble() ?? double.tryParse('${j['entry_fee']}') ?? 0;
    final max = (j['max_slots'] as num?)?.toInt() ?? 0;
    final reg = (j['registered_count'] as num?)?.toInt() ?? 0;
    final finished = (j['status'] ?? '').toString().toUpperCase() == 'FINISHED';

    String date = 'Date to be confirmed';
    if (start != null) {
      final hh = start.hour.toString().padLeft(2, '0');
      final mm = start.minute.toString().padLeft(2, '0');
      date = '${_weekdays[start.weekday - 1]}, ${_months[start.month - 1]} ${start.day} · $hh:$mm';
    }

    return StoreTournamentData(
      id: (j['id'] as num?)?.toInt(),
      title: (j['title'] ?? 'Tournament').toString(),
      game: (j['game_name'] ?? 'TCG').toString(),
      date: date,
      fee: fee <= 0 ? 'Free' : '€${fee % 1 == 0 ? fee.toStringAsFixed(0) : fee.toStringAsFixed(2)}',
      spots: finished ? 'Finished' : '$reg/$max',
      color: GameVisuals.of(gameId).color,
      gameId: gameId,
      startTime: start,
      isOfficial: j['is_official'] == true,
      isFinished: finished,
      isPrivate: j['is_private'] == true,
    );
  }
}

/// A minha avaliação de uma loja.
class StoreMyRating {
  final int stars;
  final String comment;
  const StoreMyRating({required this.stars, required this.comment});
}

class StoreProfileData {
  final int? userId;
  final String name;
  final String username;
  final String avatarUrl;
  final String bannerUrl;
  final String bio;
  final String address;
  final String openingHours;
  final String phone;
  final String website;
  final int tablesCount;
  final List<StoreTournamentData> tournaments;
  final double rating;
  final int ratingCount;
  final List<PlayerReviewData> reviews;

  final bool isVerified;

  /// 'pending' | 'approved' | 'rejected' (só para a própria loja).
  final String? status;
  final bool isOwnStore;
  final double? latitude;
  final double? longitude;
  final bool linkedToMap;
  final int upcomingCount;
  final int playersHosted;
  final bool canRate;
  final StoreMyRating? myRating;

  const StoreProfileData({
    this.userId,
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.bannerUrl,
    required this.bio,
    required this.address,
    required this.openingHours,
    required this.phone,
    this.website = '',
    required this.tablesCount,
    required this.tournaments,
    required this.rating,
    required this.ratingCount,
    required this.reviews,
    this.isVerified = false,
    this.status,
    this.isOwnStore = false,
    this.latitude,
    this.longitude,
    this.linkedToMap = false,
    this.upcomingCount = 0,
    this.playersHosted = 0,
    this.canRate = false,
    this.myRating,
  });

  bool get hasLocation => latitude != null && longitude != null;
  bool get isPending => status == 'pending';
  bool get isRejected => status == 'rejected';

  List<StoreTournamentData> get upcomingTournaments =>
      tournaments.where((t) => t.isUpcoming).toList();
  List<StoreTournamentData> get pastTournaments =>
      tournaments.where((t) => !t.isUpcoming).toList();

  /// Perfil vazio enquanto carrega.
  static StoreProfileData placeholder({String name = 'Store', int? userId}) => StoreProfileData(
        userId: userId,
        name: name,
        username: '',
        avatarUrl: '',
        bannerUrl: '',
        bio: '',
        address: '',
        openingHours: '',
        phone: '',
        tablesCount: 0,
        tournaments: const [],
        rating: 0,
        ratingCount: 0,
        reviews: const [],
      );

  factory StoreProfileData.fromApiJson(Map<String, dynamic> j) {
    double? toDouble(dynamic v) => v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));
    final name = (j['name'] ?? 'Store').toString();
    final rawUsername = j['username']?.toString().trim() ?? '';
    final my = j['my_rating'];

    return StoreProfileData(
      userId: (j['user_id'] as num?)?.toInt(),
      name: name,
      username: rawUsername.isEmpty
          ? name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')
          : rawUsername.replaceFirst('@', ''),
      // URLs completas para mostrar (caminhos /uploads passam a URL do servidor)
      avatarUrl: AvatarService.resolveAvatarUrl(j['avatar_url']?.toString()) ?? '',
      bannerUrl: AvatarService.resolveAvatarUrl(j['banner_url']?.toString()) ?? '',
      bio: (j['bio'] ?? '').toString(),
      address: (j['address'] ?? '').toString(),
      openingHours: (j['opening_hours'] ?? '').toString(),
      phone: (j['phone'] ?? '').toString(),
      website: (j['website'] ?? '').toString(),
      tablesCount: (j['tables_count'] as num?)?.toInt() ?? 0,
      tournaments: (j['tournaments'] is List ? j['tournaments'] as List : const [])
          .whereType<Map>()
          .map((t) => StoreTournamentData.fromApiJson(Map<String, dynamic>.from(t)))
          .toList(),
      rating: toDouble(j['rating']) ?? 0,
      ratingCount: (j['rating_count'] as num?)?.toInt() ?? 0,
      reviews: (j['reviews'] is List ? j['reviews'] as List : const [])
          .whereType<Map>()
          .map((r) => PlayerReviewData.fromApiJson(Map<String, dynamic>.from(r)))
          .toList(),
      isVerified: j['is_verified'] == true,
      status: j['status']?.toString(),
      isOwnStore: j['is_own_store'] == true,
      latitude: toDouble(j['latitude']),
      longitude: toDouble(j['longitude']),
      linkedToMap: j['linked_to_map'] == true,
      upcomingCount: (j['upcoming_count'] as num?)?.toInt() ?? 0,
      playersHosted: (j['players_hosted'] as num?)?.toInt() ?? 0,
      canRate: j['can_rate'] == true,
      myRating: my is Map
          ? StoreMyRating(
              stars: (my['stars'] as num?)?.toInt() ?? 0,
              comment: (my['comment'] ?? '').toString(),
            )
          : null,
    );
  }
}
