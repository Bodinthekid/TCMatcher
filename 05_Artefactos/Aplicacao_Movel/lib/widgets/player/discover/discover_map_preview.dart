import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../controllers/player/discover_map_controller.dart';
import '../../../models/player/nearby_player_model.dart';
import '../../../models/store/tcg_store_model.dart';
import '../../../theme/app_colors.dart';
import 'discover_store_info_dialog.dart';
import 'nearby_player_map_icon_helper.dart';

/// Pré-visualização do mapa na aba Discover (`google_maps_flutter`).
/// Delega a gestão do mapa/localização ao [DiscoverMapController] e a geração/cache
/// dos ícones e camadas de jogadores ao [NearbyPlayerMapIconHelper].
class DiscoverMapPreview extends StatefulWidget {
  final List<NearbyPlayerModel> nearbyPlayers;
  final ValueChanged<NearbyPlayerModel>? onPlayerSelected;

  const DiscoverMapPreview({
    super.key,
    this.nearbyPlayers = const [],
    this.onPlayerSelected,
  });

  @override
  State<DiscoverMapPreview> createState() => DiscoverMapPreviewState();
}

/// Público para o ecrã poder chamar [recenter] (botão de centrar o mapa).
class DiscoverMapPreviewState extends State<DiscoverMapPreview> {
  final _controller = DiscoverMapController();
  final _playerIconHelper = NearbyPlayerMapIconHelper();
  GoogleMapController? _googleMapController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncPlayerIcons();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPlayerIcons();
  }

  @override
  void didUpdateWidget(covariant DiscoverMapPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.nearbyPlayers, widget.nearbyPlayers)) {
      _syncPlayerIcons();
    }
  }

  @override
  void dispose() {
    _googleMapController?.dispose();
    _playerIconHelper.clearCache();
    _controller.dispose();
    super.dispose();
  }

  /// O mapa está a procurar a localização para centrar.
  bool get isCentering => _controller.isCenteringOnUser;

  /// Centra o mapa na localização atual. Devolve `false` se não conseguir.
  Future<bool> recenter() async {
    final mapController = _googleMapController;
    if (mapController == null) return false;
    return _controller.centerOnUserLocation(mapController, force: true);
  }

  double get _pixelRatio =>
      MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;

  void _syncPlayerIcons() {
    _playerIconHelper.precacheAvatars(
      players: widget.nearbyPlayers,
      pixelRatio: _pixelRatio,
      isMounted: () => mounted,
      onIconUpdated: () => setState(() {}),
    );
  }

  /// Toque numa loja: anima a câmara até ela e mostra o cartão de detalhes.
  void _openStore(TcgStoreModel store) {
    HapticFeedback.selectionClick();
    _googleMapController?.animateCamera(
      CameraUpdate.newLatLng(LatLng(store.lat, store.lon)),
    );
    showDiscoverStoreDialog(context, store);
  }

  Set<Marker> _buildStoreMarkers() {
    return _controller.stores
        .map(
          (s) => Marker(
            markerId: MarkerId('google_store_${s.id}'),
            position: LatLng(s.lat, s.lon),
            // Sem InfoWindow (balão branco do Google): ao tocar, centra o
            // mapa na loja e abre o cartão com os dados no estilo da app.
            consumeTapEvents: true,
            onTap: () => _openStore(s),
            icon: _controller.storeIcon ??
                BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
          ),
        )
        .toSet();
  }

  Set<Marker> _buildAllMarkers() {
    final playerMarkers = _playerIconHelper.buildPlayerMarkers(
      players: widget.nearbyPlayers,
      pixelRatio: _pixelRatio,
      onPlayerSelected: widget.onPlayerSelected,
    );
    return <Marker>{..._buildStoreMarkers(), ...playerMarkers};
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) {
        return Stack(
          children: [
            Positioned.fill(
              child: GoogleMap(
                initialCameraPosition: const CameraPosition(
                  target: DiscoverMapController.portugalCenter,
                  zoom: 13.0,
                ),
                onMapCreated: (mapController) {
                  _googleMapController = mapController;
                  unawaited(_controller.centerOnUserLocation(mapController));
                },
                style: _controller.darkMapStyle,
                markers: _buildAllMarkers(),
                circles: _playerIconHelper.buildPlayerCircles(
                  widget.nearbyPlayers,
                ),
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                  Factory<PanGestureRecognizer>(() => PanGestureRecognizer()),
                  Factory<ScaleGestureRecognizer>(() => ScaleGestureRecognizer()),
                  Factory<TapGestureRecognizer>(() => TapGestureRecognizer()),
                  Factory<VerticalDragGestureRecognizer>(
                    () => VerticalDragGestureRecognizer(),
                  ),
                },
                onCameraMove: (pos) => _controller.currentCenter = pos.target,
                onCameraIdle: () => _controller.loadStoresForLocation(
                  _controller.currentCenter.latitude,
                  _controller.currentCenter.longitude,
                ),
              ),
            ),
            if (_controller.isLoadingStores)
              Positioned(
                top: 110,
                right: 20,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.85),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.accentCyan,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}