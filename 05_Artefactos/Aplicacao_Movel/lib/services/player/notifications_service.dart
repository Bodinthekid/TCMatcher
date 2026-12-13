// Pedidos HTTP das notificações: GET /api/notifications/me e
// PATCH /api/notifications/me/read.
import 'package:http/http.dart' as http;
import '../../models/player/notification_item_model.dart';
import '../shared/api_http_client.dart';
import '../shared/auth_services.dart';

class NotificationsService {
  static String get _baseUrl => ApiHttpClient.baseUrl;

  static Future<({
    List<NotificationItemModel> lastWeek,
    List<NotificationItemModel> lastMonth,
    int unreadCount,
  })> fetchMyNotifications() async {
    final uri = Uri.parse('$_baseUrl/notifications/me');
    final response = await ApiHttpClient.send(
      () => http.get(
        uri,
        headers: ApiHttpClient.authHeaders(AuthService.currentToken),
      ),
      timeoutMessage: 'Timeout loading notifications.',
    );

    final data = ApiHttpClient.parseResponse(
      response,
      200,
      'Failed to load notifications.',
    );

    final rawWeek = (data['last_week'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e));
    final rawMonth = (data['last_month'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e));

    final lastWeek = rawWeek
        .map((item) =>
            NotificationItemModel.fromJson(item, NotificationPeriod.lastWeek))
        .toList();
    final lastMonth = rawMonth
        .map((item) =>
            NotificationItemModel.fromJson(item, NotificationPeriod.lastMonth))
        .toList();
    final unreadCount =
        int.tryParse('${data['unread_count'] ?? 0}') ?? 0;

    return (lastWeek: lastWeek, lastMonth: lastMonth, unreadCount: unreadCount);
  }

  static Future<void> markAllRead() async {
    try {
      final uri = Uri.parse('$_baseUrl/notifications/me/read');
      await ApiHttpClient.send(
        () => http.patch(
          uri,
          headers: ApiHttpClient.authHeaders(AuthService.currentToken),
        ),
      );
    } catch (_) {}
  }
}
