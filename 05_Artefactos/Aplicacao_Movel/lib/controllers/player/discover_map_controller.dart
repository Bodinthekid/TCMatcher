import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../models/store/tcg_store_model.dart';
import '../../services/player/nearby_player_service.dart';
import '../../services/store/store_service.dart';

/// Controlador do mapa na aba Discover.
/// Centraliza o carregamento do estilo visual, do ícone das lojas, da busca de
/// lojas por coordenada e da centralização inicial na localização do utilizador.
class DiscoverMapController extends ChangeNotifier {
  static const LatLng portugalCenter = LatLng(38.7223, -9.1393);
  static const Size storeIconSize = Size(32, 40);
  static const double userLocationZoom = 14.5;

  LatLng currentCenter = portugalCenter;
  List<TcgStoreModel> stores = [];
  bool isLoadingStores = true;
  String? darkMapStyle;
  BitmapDescriptor? storeIcon;

  bool _hasCenteredOnUser = false;
  bool _isCenteringOnUser = false;
  bool _isDisposed = false;

  DiscoverMapController() {
    _loadMapStyle();
    _loadStoreIcon();
    loadStoresForLocation(portugalCenter.latitude, portugalCenter.longitude);
  }

  /// Carrega o JSON de estilo escuro do mapa a partir dos assets.
  Future<void> _loadMapStyle() async {
    try {
      darkMapStyle = await rootBundle.loadString('assets/map_dark_style.json');
      _safeNotify();
    } catch (e) {
      debugPrint('Erro ao carregar o estilo dark do mapa: $e');
    }
  }

  /// Carrega o ícone personalizado das lojas com as dimensões definidas.
  Future<void> _loadStoreIcon() async {
    try {
      storeIcon = await BitmapDescriptor.asset(
        const ImageConfiguration(size: storeIconSize),
        'assets/icons/store_marker.png',
      );
      _safeNotify();
    } catch (e) {
      debugPrint('Erro ao carregar o ícone das lojas: $e');
    }
  }

  /// Obtém a localização atual do dispositivo e move a câmara para lá.
  /// Ao entrar só centra uma vez; com [force] (botão de centrar) centra sempre.
  /// Se falhar ou a permissão não estiver disponível, mantém o centro atual
  /// e devolve `false`.
  bool get isCenteringOnUser => _isCenteringOnUser;

  Future<bool> centerOnUserLocation(
    GoogleMapController mapController, {
    bool force = false,
  }) async {
    if (_isDisposed || _isCenteringOnUser) return false;
    if (_hasCenteredOnUser && !force) return false;

    _isCenteringOnUser = true;
    _safeNotify();
    try {
      final position = await NearbyPlayerService.getCurrentPosition();
      if (_isDisposed) return false;

      final target = LatLng(position.latitude, position.longitude);
      _hasCenteredOnUser = true;
      currentCenter = target;

      await mapController.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: target,
            zoom: userLocationZoom,
          ),
        ),
      );

      if (_isDisposed) return true;
      await loadStoresForLocation(target.latitude, target.longitude);
      return true;
    } catch (_) {
      // Mantém o centro atual/fallback caso GPS ou permissão falhem.
      return false;
    } finally {
      _isCenteringOnUser = false;
      _safeNotify();
    }
  }

  /// Busca as lojas próximas da coordenada informada e atualiza o estado.
  Future<void> loadStoresForLocation(double lat, double lon) async {
    if (_isDisposed) return;

    isLoadingStores = true;
    _safeNotify();

    try {
      final fetchedStores = await StoreService.getNearbyStores(lat, lon);
      if (_isDisposed) return;
      stores = fetchedStores;
    } catch (e) {
      debugPrint('Erro ao carregar lojas próximas: $e');
    } finally {
      isLoadingStores = false;
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}