import 'package:flutter/material.dart';
import '../../data/store/default_store_profile_mock.dart';
import '../player/player_profile_data.dart';

class StoreTournamentData {
  final String title;
  final String game;
  final String date;
  final String fee;
  final String spots;
  final Color color;

  const StoreTournamentData({
    required this.title,
    required this.game,
    required this.date,
    required this.fee,
    required this.spots,
    required this.color,
  });
}

class StoreProfileData {
  final String name;
  final String username;
  final String avatarUrl;
  final String bannerUrl;
  final String bio;
  final String address;
  final String openingHours;
  final String phone;
  final int tablesCount;
  final List<StoreTournamentData> tournaments;
  final double rating;
  final int ratingCount;
  final List<PlayerReviewData> reviews;

  const StoreProfileData({
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.bannerUrl,
    required this.bio,
    required this.address,
    required this.openingHours,
    required this.phone,
    required this.tablesCount,
    required this.tournaments,
    required this.rating,
    required this.ratingCount,
    required this.reviews,
  });

  StoreProfileData copyWith({
    String? name,
    String? username,
    String? avatarUrl,
    String? bannerUrl,
    String? bio,
    String? address,
    String? openingHours,
    String? phone,
  }) {
    return StoreProfileData(
      name: name ?? this.name,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      bio: bio ?? this.bio,
      address: address ?? this.address,
      openingHours: openingHours ?? this.openingHours,
      phone: phone ?? this.phone,
      tablesCount: tablesCount,
      tournaments: tournaments,
      rating: rating,
      ratingCount: ratingCount,
      reviews: reviews,
    );
  }

  static const StoreProfileData defaultStore = kDefaultStoreProfile;
}
