import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../../models/player/nearby_player_model.dart';
import '../../../theme/app_colors.dart';
import 'nearby_players_sheet_header.dart';
import 'nearby_players_sliver_list.dart';

/// Sheet deslizável inferior da aba Discover que apresenta o cabeçalho com
/// a contagem real de jogadores próximos e a lista rolável de jogadores.
class DiscoverNearbyPlayersSheet extends StatelessWidget {
  final DraggableScrollableController controller;
  final double initialChildSize;
  final double minChildSize;
  final double maxChildSize;
  final List<double> snapSizes;
  final bool isSheetExpanded;
  final double paddingBottom;
  final VoidCallback onToggleSheet;
  final List<NearbyPlayerModel> players;
  final bool isLoading;
  final ValueChanged<NearbyPlayerModel>? onPlayerTap;

  static const double _headerHeight = 76;

  const DiscoverNearbyPlayersSheet({
    super.key,
    required this.controller,
    required this.initialChildSize,
    required this.minChildSize,
    required this.maxChildSize,
    required this.snapSizes,
    required this.isSheetExpanded,
    required this.paddingBottom,
    required this.onToggleSheet,
    this.players = const [],
    this.isLoading = false,
    this.onPlayerTap,
  });

  @override
  Widget build(BuildContext context) {
    // No Chrome (web) o mapa é um elemento HTML: o PointerInterceptor tem de
    // cobrir SÓ a folha visível, senão bloqueia o mapa e o painel de cima.
    return Positioned.fill(
      child: DraggableScrollableSheet(
          controller: controller,
          initialChildSize: initialChildSize,
          minChildSize: minChildSize,
          maxChildSize: maxChildSize,
          snap: true,
          snapSizes: snapSizes,
          builder: (_, scrollController) => PointerInterceptor(
            child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.96),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: const Border(
                top: BorderSide(color: AppColors.cardBorder),
                left: BorderSide(color: AppColors.cardBorder),
                right: BorderSide(color: AppColors.cardBorder),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              child: CustomScrollView(
                controller: scrollController,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
                slivers: [
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: NearbyPlayersSheetHeaderDelegate(
                      height: _headerHeight,
                      isSheetExpanded: isSheetExpanded,
                      isLoading: isLoading,
                      playerCount: players.length,
                      onToggleSheet: onToggleSheet,
                    ),
                  ),
                  SliverAnimatedOpacity(
                    opacity: isSheetExpanded ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 120),
                    sliver: SliverIgnorePointer(
                      ignoring: !isSheetExpanded,
                      sliver: SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          2,
                          20,
                          20 + paddingBottom,
                        ),
                        sliver: NearbyPlayersSliverList(
                          players: players,
                          isLoading: isLoading,
                          onPlayerTap: onPlayerTap,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}