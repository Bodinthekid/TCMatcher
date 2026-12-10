import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

/// Avatar circular reutilizável para jogadores próximos.
/// Exibe a foto em círculo quando `avatarUrl` é válido e faz *fallback*
/// automático para as iniciais do jogador caso seja nulo ou falhe o carregamento.
class NearbyPlayerAvatar extends StatelessWidget {
  final String name;
  final String? avatarUrl;
  final double size;
  final Color borderColor;
  final bool showReadyDot;
  final bool isReady;

  const NearbyPlayerAvatar({
    super.key,
    required this.name,
    this.avatarUrl,
    this.size = 46,
    this.borderColor = AppColors.accentCyan,
    this.showReadyDot = false,
    this.isReady = true,
  });

  /// Extrai até 2 iniciais do nome para usar como *fallback* visual limpo.
  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length.clamp(1, 2)).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final cleanUrl = avatarUrl?.trim();
    final hasValidUrl = cleanUrl != null &&
        cleanUrl.isNotEmpty &&
        (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://'));

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Moldura circular com borda destacada
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceLight,
              border: Border.all(color: borderColor, width: 1.8),
            ),
            child: ClipOval(
              child: hasValidUrl
                  ? Image.network(
                      cleanUrl,
                      fit: BoxFit.cover,
                      // Enquanto a imagem descarrega, mostra o *fallback*
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return _buildFallback();
                      },
                      // Se o URL falhar ou der 404/erro de rede, mostra o *fallback*
                      errorBuilder: (context, error, stackTrace) {
                        return _buildFallback();
                      },
                    )
                  : _buildFallback(),
            ),
          ),

          // Indicador opcional de disponibilidade no canto inferior direito
          if (showReadyDot)
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                width: size * 0.28,
                height: size * 0.28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isReady
                      ? AppColors.statusAvailable
                      : AppColors.textSecondary,
                  border: Border.all(
                    color: AppColors.surface,
                    width: 1.6,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Fallback circular com iniciais quando não existe foto ou a imagem falha.
  Widget _buildFallback() {
    return Container(
      color: AppColors.surfaceLight,
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}