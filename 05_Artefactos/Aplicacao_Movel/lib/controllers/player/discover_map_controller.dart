import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../models/store/tcg_store_model.dart';
import '../../services/store/store_service.dart';

class DiscoverMapController extends ChangeNotifier {
  static const LatLng portugalCenter = LatLng(38.7223, -9.1393);

  LatLng currentCenter = portugalCenter;
  List<TcgStoreModel> stores = [];
  bool isLoadingStores = true;
  String? darkMapStyle;
  BitmapDescriptor? storeIcon;

  DiscoverMapController() {
    _loadMapStyle();
    _loadStoreIcon();
    loadStoresForLocation(portugalCenter.latitude, portugalCenter.longitude);
  }

  Future<void> _loadMapStyle() async {
    try {
      darkMapStyle = await rootBundle.loadString('assets/map_dark_style.json');
      notifyListeners();
    } catch (e) {
      debugPrint('Erro ao carregar o estilo dark do mapa: $e');
    }
  }

  Future<void> _loadStoreIcon() async {
    try {
      storeIcon = await BitmapDescriptor.asset(
        const ImageConfiguration(size: Size(32, 40)),
        'assets/icons/store_marker.png',
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Erro ao carregar o ícone das lojas: $e');
    }
  }

  Future<void> loadStoresForLocation(double lat, double lon) async {
    isLoadingStores = true;
    notifyListeners();
    stores = await StoreService.getNearbyStores(lat, lon);
    isLoadingStores = false;
    notifyListeners();
  }
}
