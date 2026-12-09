import 'package:flutter/material.dart';

import '../../../data/tutorial_mock_data.dart';
import '../../../theme/app_colors.dart';
import '../../discover/discover_nearby_players_sheet.dart';
import '../../discover/discover_top_panel.dart';

/// Ecrã de demonstração "Discover": a mesma composição do [DiscoverScreen]
/// (mapa, painel de pesquisa e folha "Nearby Players"), mas com o mapa numa
/// imagem fixa em vez do Google Maps, para funcionar sem localização nem API.
class DiscoverMock extends StatefulWidget {
  const DiscoverMock({super.key});

  @override
  State<DiscoverMock> createState() => _DiscoverMockState();
}

class _DiscoverMockState extends State<DiscoverMock> {
  // Mesmos tamanhos da folha no DiscoverScreen.
  static const double _collapsedSize = 0.13;
  static const double _initialSize = 0.42;

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void dispose() {
    _sheetController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/tutorial/map_dark.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
          DiscoverTopPanel(
            searchFocusNode: _searchFocusNode,
            isTopExpanded: false,
            selectedGameFilters: const {},
            availableToPlay: true,
            onToggleTopPanel: () {},
            onFilterSelected: (_) {},
            onAvailableToPlayChanged: (_) {},
          ),
          DiscoverNearbyPlayersSheet(
            controller: _sheetController,
            initialChildSize: _initialSize,
            minChildSize: _collapsedSize,
            maxChildSize: _initialSize,
            snapSizes: const [_collapsedSize, _initialSize],
            isSheetExpanded: true,
            paddingBottom: MediaQuery.of(context).padding.bottom,
            onToggleSheet: () {},
            players: tutorialNearbyPlayers,
            isLoading: false,
          ),
        ],
      ),
    );
  }
}
