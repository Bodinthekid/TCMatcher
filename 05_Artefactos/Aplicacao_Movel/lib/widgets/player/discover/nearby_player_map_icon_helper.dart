import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import '../../../models/player/nearby_player_model.dart';
import '../../../theme/app_colors.dart';

/// Encapsula o download, cache e desenho de ícones de jogadores próximos no mapa,
/// mantendo a proporção `4:5` (`Size(38, 48)`) alinhada ao ícone das lojas e
/// montando os círculos de área aproximada (~350 m) e marcadores.
class NearbyPlayerMapIconHelper {
  static const double approximateAreaRadiusMeters = 350.0;
  static const Size markerLogicalSize = Size(38, 48);

  final Map<String, BitmapDescriptor> _iconCache = {};
  final Set<String> _loadingKeys = {};

  /// Pré-carrega e guarda em cache os bitmaps dos jogadores visíveis.
  /// Invoca [onIconUpdated] sempre que um novo ícone fica pronto para repintar.
  void precacheAvatars({
    required List<NearbyPlayerModel> players,
    required double pixelRatio,
    required bool Function() isMounted,
    required VoidCallback onIconUpdated,
  }) {
    for (final player in players) {
      final cacheKey = _cacheKey(player, pixelRatio);
      if (_iconCache.containsKey(cacheKey) || _loadingKeys.contains(cacheKey)) {
        continue;
      }

      final cleanUrl = player.avatarUrl?.trim();
      final hasValidUrl = cleanUrl != null &&
          cleanUrl.isNotEmpty &&
          (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://'));

      if (!hasValidUrl) {
        unawaited(
          _setFallbackIcon(
            cacheKey: cacheKey,
            player: player,
            pixelRatio: pixelRatio,
            isMounted: isMounted,
            onIconUpdated: onIconUpdated,
          ),
        );
        continue;
      }

      _loadingKeys.add(cacheKey);
      unawaited(
        _loadAvatarDescriptor(
          cacheKey: cacheKey,
          url: cleanUrl,
          player: player,
          pixelRatio: pixelRatio,
          isMounted: isMounted,
          onIconUpdated: onIconUpdated,
        ),
      );
    }
  }

  /// Monta os [Circle] de área aproximada para jogadores com coordenadas válidas.
  Set<Circle> buildPlayerCircles(List<NearbyPlayerModel> players) {
    return players
        .where((player) => player.hasValidCoordinates)
        .map(
          (player) => Circle(
            circleId: CircleId('nearby_player_area_${player.userId}'),
            center: LatLng(player.lat, player.lon),
            radius: approximateAreaRadiusMeters,
            fillColor: AppColors.accentCyan.withValues(alpha: 0.14),
            strokeColor: AppColors.accentCyan.withValues(alpha: 0.70),
            strokeWidth: 2,
          ),
        )
        .toSet();
  }

  /// Monta os [Marker] dos jogadores com ícone em cache ou fallback padrão.
  Set<Marker> buildPlayerMarkers({
    required List<NearbyPlayerModel> players,
    required double pixelRatio,
    ValueChanged<NearbyPlayerModel>? onPlayerSelected,
  }) {
    return players
        .where((player) => player.hasValidCoordinates)
        .map((player) {
      final cacheKey = _cacheKey(player, pixelRatio);
      final icon = _iconCache[cacheKey] ??
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan);

      return Marker(
        markerId: MarkerId('nearby_player_${player.userId}'),
        position: LatLng(player.lat, player.lon),
        anchor: const Offset(0.5, 0.5),
        icon: icon,
        onTap: () => onPlayerSelected?.call(player),
      );
    }).toSet();
  }

  void clearCache() {
    _iconCache.clear();
    _loadingKeys.clear();
  }

  String _cacheKey(NearbyPlayerModel player, double pixelRatio) {
    return '${player.userId}_${player.avatarUrl ?? ''}_${pixelRatio.toStringAsFixed(2)}';
  }

  Future<void> _setFallbackIcon({
    required String cacheKey,
    required NearbyPlayerModel player,
    required double pixelRatio,
    required bool Function() isMounted,
    required VoidCallback onIconUpdated,
  }) async {
    try {
      final fallbackDescriptor = await _buildMatchedSizePlayerBitmap(
        imageBytes: null,
        initial: _initialFor(player.name),
        borderColor: AppColors.accentCyan,
        pixelRatio: pixelRatio,
      );
      if (!isMounted()) return;
      _iconCache[cacheKey] = fallbackDescriptor;
      onIconUpdated();
    } catch (_) {
      // Mantém o marcador padrão de fallback caso falhe.
    }
  }

  Future<void> _loadAvatarDescriptor({
    required String cacheKey,
    required String url,
    required NearbyPlayerModel player,
    required double pixelRatio,
    required bool Function() isMounted,
    required VoidCallback onIconUpdated,
  }) async {
    try {
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        throw Exception('Failed to download avatar (${response.statusCode})');
      }

      final descriptor = await _buildMatchedSizePlayerBitmap(
        imageBytes: response.bodyBytes,
        initial: _initialFor(player.name),
        borderColor: AppColors.accentCyan,
        pixelRatio: pixelRatio,
      );

      if (!isMounted()) return;
      _iconCache[cacheKey] = descriptor;
      onIconUpdated();
    } catch (_) {
      await _setFallbackIcon(
        cacheKey: cacheKey,
        player: player,
        pixelRatio: pixelRatio,
        isMounted: isMounted,
        onIconUpdated: onIconUpdated,
      );
    } finally {
      _loadingKeys.remove(cacheKey);
    }
  }

  Future<BitmapDescriptor> _buildMatchedSizePlayerBitmap({
    required Uint8List? imageBytes,
    required String initial,
    required Color borderColor,
    required double pixelRatio,
  }) async {
    final int widthPx =
        (markerLogicalSize.width * pixelRatio).round().clamp(36, 260);
    final int heightPx =
        (markerLogicalSize.height * pixelRatio).round().clamp(45, 320);

    final double w = widthPx.toDouble();
    final double h = heightPx.toDouble();

    final double circleRadius = w * 0.45;
    final double borderWidth = (w * 0.085).clamp(1.5, 8.0);
    final Offset circleCenter = Offset(w / 2, h / 2);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final bgPaint = Paint()..color = AppColors.surface;
    canvas.drawCircle(circleCenter, circleRadius, bgPaint);

    final double innerRadius =
        (circleRadius - borderWidth).clamp(2.0, circleRadius);
    final clipPath = Path()
      ..addOval(Rect.fromCircle(center: circleCenter, radius: innerRadius));
    canvas.save();
    canvas.clipPath(clipPath);

    bool drewPhoto = false;
    if (imageBytes != null && imageBytes.isNotEmpty) {
      try {
        final int targetSide = (innerRadius * 2).round().clamp(16, 260);
        final codec = await ui.instantiateImageCodec(
          imageBytes,
          targetWidth: targetSide,
          targetHeight: targetSide,
        );
        final frame = await codec.getNextFrame();
        final image = frame.image;

        final srcRect = Rect.fromLTWH(
          0,
          0,
          image.width.toDouble(),
          image.height.toDouble(),
        );
        final dstRect = Rect.fromCircle(
          center: circleCenter,
          radius: innerRadius,
        );
        canvas.drawImageRect(image, srcRect, dstRect, Paint());
        drewPhoto = true;
      } catch (_) {
        drewPhoto = false;
      }
    }

    if (!drewPhoto) {
      final fontSize = (innerRadius * 1.15).clamp(9.0, 52.0);
      final textPainter = TextPainter(
        text: TextSpan(
          text: initial,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(
          circleCenter.dx - textPainter.width / 2,
          circleCenter.dy - textPainter.height / 2,
        ),
      );
    }

    canvas.restore();

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    canvas.drawCircle(circleCenter, circleRadius - borderWidth / 2, borderPaint);

    final picture = recorder.endRecording();
    final img = await picture.toImage(widthPx, heightPx);
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan);
    }

    return BitmapDescriptor.bytes(
      byteData.buffer.asUint8List(),
      width: markerLogicalSize.width,
      height: markerLogicalSize.height,
    );
  }

  String _initialFor(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'P';
    return trimmed[0].toUpperCase();
  }
}