// Modelo das definições do jogador guardadas no telemóvel.
class AppSettingsModel {
  final bool pushEnabled;
  final bool matchAlerts;
  final bool communityDms;
  final bool tournamentReminders;
  final bool connectionRequests;
  final bool useKm;
  final bool showOnlineStatus;
  final bool shareApproxLocation;
  final bool allowNonConnDms;
  final bool showMatchHistory;

  const AppSettingsModel({
    this.pushEnabled = true,
    this.matchAlerts = true,
    this.communityDms = true,
    this.tournamentReminders = true,
    this.connectionRequests = true,
    this.useKm = true,
    this.showOnlineStatus = true,
    this.shareApproxLocation = true,
    this.allowNonConnDms = true,
    this.showMatchHistory = true,
  });

  AppSettingsModel copyWith({
    bool? pushEnabled,
    bool? matchAlerts,
    bool? communityDms,
    bool? tournamentReminders,
    bool? connectionRequests,
    bool? useKm,
    bool? showOnlineStatus,
    bool? shareApproxLocation,
    bool? allowNonConnDms,
    bool? showMatchHistory,
  }) {
    return AppSettingsModel(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      matchAlerts: matchAlerts ?? this.matchAlerts,
      communityDms: communityDms ?? this.communityDms,
      tournamentReminders: tournamentReminders ?? this.tournamentReminders,
      connectionRequests: connectionRequests ?? this.connectionRequests,
      useKm: useKm ?? this.useKm,
      showOnlineStatus: showOnlineStatus ?? this.showOnlineStatus,
      shareApproxLocation: shareApproxLocation ?? this.shareApproxLocation,
      allowNonConnDms: allowNonConnDms ?? this.allowNonConnDms,
      showMatchHistory: showMatchHistory ?? this.showMatchHistory,
    );
  }
}