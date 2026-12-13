// Modelo das definições da conta de loja guardadas no telemóvel.
class StoreSettingsModel {
  final bool pushEnabled;
  final bool tournamentSignups;
  final bool communityMessages;
  final bool newReviews;
  final bool eventReminders;
  final bool showOnDiscoverMap;
  final bool openCommunityJoins;
  final bool showTableAvailability;

  const StoreSettingsModel({
    this.pushEnabled = true,
    this.tournamentSignups = true,
    this.communityMessages = true,
    this.newReviews = true,
    this.eventReminders = true,
    this.showOnDiscoverMap = true,
    this.openCommunityJoins = true,
    this.showTableAvailability = true,
  });

  StoreSettingsModel copyWith({
    bool? pushEnabled,
    bool? tournamentSignups,
    bool? communityMessages,
    bool? newReviews,
    bool? eventReminders,
    bool? showOnDiscoverMap,
    bool? openCommunityJoins,
    bool? showTableAvailability,
  }) {
    return StoreSettingsModel(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      tournamentSignups: tournamentSignups ?? this.tournamentSignups,
      communityMessages: communityMessages ?? this.communityMessages,
      newReviews: newReviews ?? this.newReviews,
      eventReminders: eventReminders ?? this.eventReminders,
      showOnDiscoverMap: showOnDiscoverMap ?? this.showOnDiscoverMap,
      openCommunityJoins: openCommunityJoins ?? this.openCommunityJoins,
      showTableAvailability: showTableAvailability ?? this.showTableAvailability,
    );
  }
}