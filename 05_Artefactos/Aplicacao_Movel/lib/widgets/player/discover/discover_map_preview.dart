import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../controllers/player/discover_map_controller.dart';
import '../../../theme/app_colors.dart';
import 'discover_store_info_dialog.dart';

class DiscoverMapPreview extends StatefulWidget {
  const DiscoverMapPreview({super.key});

  @override
  State<DiscoverMapPreview> createState() => _DiscoverMapPreviewState();
}

class _DiscoverMapPreviewState extends State<DiscoverMapPreview> {
  final _controller = DiscoverMapController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) {
        final markers = _controller.stores
            .map((s) => Marker(
                  markerId: MarkerId('google_store_${s.id}'),
                  position: LatLng(s.lat, s.lon),
                  infoWindow: InfoWindow(
                    title: s.name,
                    snippet: s.address,
                    onTap: () => showDiscoverStoreDialog(context, s),
                  ),
                  icon: _controller.storeIcon ??
                      BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
                ))
            .toSet();

        return Stack(
          children: [
            Positioned.fill(
              child: GoogleMap(
                initialCameraPosition: const CameraPosition(
                  target: DiscoverMapController.portugalCenter,
                  zoom: 13.0,
                ),
                style: _controller.darkMapStyle,
                markers: markers,
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                  Factory<PanGestureRecognizer>(() => PanGestureRecognizer()),
                  Factory<ScaleGestureRecognizer>(() => ScaleGestureRecognizer()),
                  Factory<TapGestureRecognizer>(() => TapGestureRecognizer()),
                  Factory<VerticalDragGestureRecognizer>(() => VerticalDragGestureRecognizer()),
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
                      width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accentCyan),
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
