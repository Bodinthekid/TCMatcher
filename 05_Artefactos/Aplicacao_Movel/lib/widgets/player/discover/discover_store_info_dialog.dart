// Cartão com as informações de uma loja tocada no mapa (Discover).
// Substitui a InfoWindow branca do Google Maps por uma bottom sheet no estilo
// da app: ícone, nome, selo (verificada / na app / só Google Maps), distância,
// morada, telefone, horário e ações (copiar morada, ver perfil da loja).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../../../models/store/store_profile_data.dart';
import '../../../models/store/tcg_store_model.dart';
import '../../../screens/store/store_profile_screen.dart';
import '../../../theme/app_colors.dart';

/// Abre o cartão da loja como bottom sheet (mantém o nome antigo da função
/// para não mudar quem a chama).
Future<void> showDiscoverStoreDialog(BuildContext context, TcgStoreModel store) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => DiscoverStoreInfoSheet(store: store),
  );
}

class DiscoverStoreInfoSheet extends StatelessWidget {
  final TcgStoreModel store;

  const DiscoverStoreInfoSheet({super.key, required this.store});

  /// A loja tem conta na app (pode abrir-se o perfil).
  bool get _onApp => store.storeUserId != null;

  /// Distância à última posição conhecida do utilizador (null se não houver).
  Future<double?> _distanceMeters() async {
    try {
      final pos = await Geolocator.getLastKnownPosition();
      if (pos == null) return null;
      return Geolocator.distanceBetween(pos.latitude, pos.longitude, store.lat, store.lon);
    } catch (_) {
      return null;
    }
  }

  static String _formatDistance(double m) =>
      m < 1000 ? '${m.round()} m away' : '${(m / 1000).toStringAsFixed(1)} km away';

  void _copyAddress(BuildContext context) {
    Clipboard.setData(ClipboardData(text: store.address));
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Address copied to clipboard')),
    );
  }

  void _openProfile(BuildContext context) {
    final nav = Navigator.of(context);
    nav.pop(); // fecha a sheet antes de abrir o perfil
    nav.push(
      MaterialPageRoute(
        builder: (_) => StoreProfileScreen(
          // Só o userId interessa: o controller carrega o resto da API.
          storeData: StoreProfileData(
            userId: store.storeUserId,
            name: store.name,
            username: '',
            avatarUrl: '',
            bannerUrl: '',
            bio: '',
            address: store.address,
            openingHours: store.openingHours ?? '',
            phone: store.phone ?? '',
            tablesCount: 0,
            tournaments: const [],
            rating: 0,
            ratingCount: 0,
            reviews: const [],
            isVerified: store.isVerified,
          ),
          showBackButton: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      margin: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottomInset),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Pega da sheet
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.cardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Cabeçalho: ícone + nome + selo
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primaryPurpleDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primaryPurple.withValues(alpha: 0.6)),
                ),
                child: const Icon(Icons.storefront_rounded, color: AppColors.primaryPurple, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _StoreBadge(store: store),
                  ],
                ),
              ),
            ],
          ),

          // Distância (só aparece se houver localização)
          FutureBuilder<double?>(
            future: _distanceMeters(),
            builder: (_, snap) {
              final d = snap.data;
              if (d == null) return const SizedBox(height: 16);
              return Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 2),
                child: Row(
                  children: [
                    const Icon(Icons.near_me_rounded, size: 16, color: AppColors.accentCyan),
                    const SizedBox(width: 6),
                    Text(
                      _formatDistance(d),
                      style: const TextStyle(
                        color: AppColors.accentCyan,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 12),

          // Detalhes: morada, telefone e horário (estes dois só se existirem)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _InfoRow(icon: Icons.location_on_outlined, text: store.address),
                if ((store.phone ?? '').trim().isNotEmpty) ...[
                  const Divider(height: 1, color: AppColors.cardBorder),
                  _InfoRow(icon: Icons.phone_outlined, text: store.phone!.trim()),
                ],
                if ((store.openingHours ?? '').trim().isNotEmpty) ...[
                  const Divider(height: 1, color: AppColors.cardBorder),
                  _InfoRow(icon: Icons.schedule_rounded, text: store.openingHours!.trim()),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Ações
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _copyAddress(context),
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy address'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.cardBorder),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              if (_onApp) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _openProfile(context),
                    icon: const Icon(Icons.storefront_rounded, size: 18),
                    label: const Text('View store'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryPurple,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ],
          ),

          // Lojas só do Google: nota discreta sobre a origem dos dados
          if (!_onApp)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Center(
                child: Text(
                  'Data from Google Maps · not on TCMatcher yet',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Selo de estado: verificada (ciano), na app (roxo) ou só Google Maps (cinza).
class _StoreBadge extends StatelessWidget {
  final TcgStoreModel store;

  const _StoreBadge({required this.store});

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String label, Color color) = store.isVerified
        ? (Icons.verified_rounded, 'Verified store', AppColors.accentCyan)
        : store.storeUserId != null
            ? (Icons.check_circle_outline_rounded, 'On TCMatcher', AppColors.primaryPurple)
            : (Icons.map_outlined, 'Google Maps', AppColors.textSecondary);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Linha de detalhe (ícone + texto) dentro do bloco de informações.
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
