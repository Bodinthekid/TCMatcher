import 'package:http/http.dart' as http;
import '../../models/player/notification_item_model.dart';
import '../shared/api_http_client.dart';
import '../shared/auth_services.dart';

class NotificationsService {
  static String get _baseUrl => ApiHttpClient.baseUrl;

  static Future<({
    List<NotificationItemModel> lastWeek,
    List<NotificationItemModel> lastMonth,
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
        .whereType<Map<String, dynamic>>();
    final rawMonth = (data['last_month'] as List? ?? [])
        .whereType<Map<String, dynamic>>();

    final lastWeek = <NotificationItemModel>[];
    for (final item in rawWeek) {
      lastWeek.add(
        NotificationItemModel.fromJson(item, NotificationPeriod.lastWeek),
      );
    }

    final lastMonth = <NotificationItemModel>[];
    for (final item in rawMonth) {
      lastMonth.add(
        NotificationItemModel.fromJson(item, NotificationPeriod.lastMonth),
      );
    }

    return (lastWeek: lastWeek, lastMonth: lastMonth);
  }
}