// Visualizador de fotos em ecrã inteiro (fundo escuro, zoom com os dedos,
// tocar fora ou no X para fechar). Usado na foto de perfil.
import 'dart:io';
import 'package:flutter/material.dart';
import '../../services/shared/avatar_services.dart';
import '../../theme/app_colors.dart';

/// Devolve o ImageProvider da foto (URL do servidor ou ficheiro local), ou null.
ImageProvider? photoProviderFor(String? rawUrl) {
  final clean = rawUrl?.trim() ?? '';
  if (clean.isEmpty) return null;
  final network = AvatarService.resolveAvatarUrl(clean);
  if (network != null) return NetworkImage(network);
  final file = File(clean);
  if (!clean.contains('://') && file.existsSync()) return FileImage(file);
  return null;
}

/// Abre a foto em ecrã inteiro. Não faz nada se não houver foto.
Future<void> showPhotoViewer(
  BuildContext context, {
  required String? imageUrl,
  String? title,
  Object? heroTag,
}) async {
  final provider = photoProviderFor(imageUrl);
  if (provider == null) return;
  await Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black,
      barrierDismissible: true,
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, _, _) => _PhotoViewerPage(provider: provider, title: title, heroTag: heroTag),
      transitionsBuilder: (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
    ),
  );
}

class _PhotoViewerPage extends StatelessWidget {
  final ImageProvider provider;
  final String? title;
  final Object? heroTag;

  const _PhotoViewerPage({required this.provider, this.title, this.heroTag});

  @override
  Widget build(BuildContext context) {
    final image = Image(
      image: provider,
      fit: BoxFit.contain,
      loadingBuilder: (_, child, progress) => progress == null
          ? child
          : const Center(child: CircularProgressIndicator(color: AppColors.accentCyan)),
      errorBuilder: (_, _, _) => const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.broken_image_outlined, color: AppColors.textMuted, size: 48),
            SizedBox(height: 8),
            Text('Could not load the photo', style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // Tocar no fundo fecha
            Positioned.fill(
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(color: Colors.transparent),
              ),
            ),
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: Center(
                  child: heroTag == null ? image : Hero(tag: heroTag!, child: image),
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white, size: 26),
                  ),
                  if (title != null && title!.isNotEmpty)
                    Expanded(
                      child: Text(
                        title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
