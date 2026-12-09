import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../models/store/tcg_store_model.dart'; // ðŸ‘ˆ ImportaÃ§Ã£o limpa do Model

/// ServiÃ§o responsÃ¡vel por gerir as requisiÃ§Ãµes HTTP relacionadas com as Lojas (Stores)
/// junto da API backend do TCMatcher (Node.js/Express).
class StoreService {

  /// ObtÃ©m o URL base da API a partir das variÃ¡veis de ambiente (`.env`).
  /// Caso nÃ£o esteja definido no `.env`, utiliza por predefiniÃ§Ã£o o IP de localhost 
  /// otimizado para o emulador Android (`10.0.2.2`).
  static String get baseUrl => dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:3000/api';

  /// Procura e retorna uma lista de lojas de TCG prÃ³ximas com base nas coordenadas geogrÃ¡ficas.
  /// Faz um pedido `GET` ao endpoint `/stores/nearby`, enviando a latitude (`lat`), 
  /// a longitude (`lon`) e um raio de abrangÃªncia padrÃ£o (por exemplo, 5000 metros / 5km).
  /// Retorna uma lista de objetos [TcgStoreModel] em caso de sucesso, ou uma lista vazia `[]`
  /// caso ocorra algum erro na rede ou no servidor, blindando a interface (UI) contra falhas.
  static Future<List<TcgStoreModel>> getNearbyStores(double lat, double lon) async {
    try {
      // ConstrÃ³i o URL completo com os parÃ¢metros de consulta de geolocalizaÃ§Ã£o
      final url = Uri.parse('$baseUrl/stores/nearby?lat=$lat&lon=$lon&radius=5000');
      debugPrint('ðŸ”— URL exato a ser chamado pelo Flutter: $url');
      // Executa a requisiÃ§Ã£o HTTP GET de forma assÃ­ncrona
      final response = await http.get(url);
      debugPrint('ðŸ“¡ Status Code recebido: ${response.statusCode}');
      
      // Valida se o servidor respondeu com sucesso (Status Code 200)
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List storesJson = data['stores'];
        
        // Mapeia cada elemento da lista JSON para uma instÃ¢ncia do TcgStoreModel
        return storesJson.map((json) => TcgStoreModel.fromJson(json)).toList();
      } else {
        throw Exception('Erro ao carregar lojas prÃ³ximas do servidor.');
      }
    } catch (e) {
      // Regista o erro detalhado na consola para fins de depuraÃ§Ã£o (debug)
      debugPrint('Erro no StoreService: $e');
      
      // Retorna uma lista vazia para evitar que a aplicaÃ§Ã£o faÃ§a crash e proteja o mapa
      return [];
    }
  }
}
