import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../models/store/tcg_store_model.dart';
import '../shared/api_http_client.dart';

class StoreService {
  static String get baseUrl => ApiHttpClient.baseUrl;

  static Future<List<TcgStoreModel>> getNearbyStores(double lat, double lon) async {
    try {
      final url = Uri.parse('$baseUrl/stores/nearby?lat=$lat&lon=$lon&radius=5000');
      final response = await ApiHttpClient.send(() => http.get(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final rawStores = data is Map ? data['stores'] : null;
        if (rawStores is! List) return [];
        return rawStores
            .whereType<Map>()
            .map((j) => TcgStoreModel.fromJson(Map<String, dynamic>.from(j)))
            .toList();
      } else {
        throw Exception('Erro ao carregar lojas próximas do servidor.');
      }
    } catch (e) {
      debugPrint('Erro no StoreService: $e');
      return [];
    }
  }
}
