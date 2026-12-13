import 'package:flutter/material.dart';
import '../../controllers/player/match_controller.dart';
import '../../controllers/player/matchmaking_controller.dart';
import '../../models/player/matchmaking_models.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/community/community_search_pill.dart';
import '../../widgets/player/matchmaking/active_match_card.dart';
import '../../widgets/player/matchmaking/challenge_sheet.dart';
import '../../widgets/player/matchmaking/game_format_sheet.dart';
import '../../widgets/player/matchmaking/matchmaking_action_button.dart';
import '../../widgets/player/matchmaking/matchmaking_filters_bar.dart';
import '../../widgets/player/matchmaking/matchmaking_header.dart';
import '../../widgets/player/matchmaking/matchmaking_player_card.dart';
import '../../widgets/player/matchmaking/matchmaking_status_banner.dart';
import '../../widgets/player/matchmaking/players_section.dart';
import '../../widgets/player/matchmaking/strong_match_card.dart';
import '../../widgets/player/matchmaking/table_bar.dart';
import '../../widgets/player/matchmaking/in_person_card.dart';
import '../../widgets/player/matchmaking/qr_format_sheet.dart';
import '../shared/settings_screen.dart';
import 'qr_host_screen.dart';
import 'qr_scan_screen.dart';

class MatchmakingScreen extends StatefulWidget {
  const MatchmakingScreen({super.key});

  @override
  State<MatchmakingScreen> createState() => _MatchmakingScreenState();
}

class _MatchmakingScreenState extends State<MatchmakingScreen> {
  final MatchmakingController _controller = MatchmakingController.instance;
  final MatchController _matches = MatchController.instance;
  final TextEditingController _searchController = TextEditingController();
  final GlobalKey _matchesSectionKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _controller.loadFormats();
    _matches.loadSectionPreference();
    _searchController.text = _controller.searchQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openSettings() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  void _openGameFormat() {
    _controller.loadFormats(force: _controller.formats.isEmpty);
    showGameFormatSheet(context: context, controller: _controller);
  }

  void _clearSearch() {
    _searchController.clear();
    _controller.clearSearch();
    FocusScope.of(context).unfocus();
  }

  Widget _infoBox({
    required IconData icon,
    required String title,
    required String message,
    Widget? action,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.accentCyan, size: 30),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
          if (action != null) ...[const SizedBox(height: 12), action],
        ],
      ),
    );
  }

  // --- Desafios ---------------------------------------------------------

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _openChallenge(List<MatchmakingPlayer> players, String origin) async {
    final prefs = _controller.preferences;
    final sent = await showChallengeSheet(
      context: context,
      players: players,
      formats: _controller.formatsForGame(prefs.gameId),
      initialFormatId: prefs.formatId,
      initialStyle: prefs.playStyle,
      initialStartTime: prefs.startTime,
      origin: origin,
    );
    if (sent == true && mounted) {
      _snack(players.length == 1
          ? 'Challenge sent to ${players.first.name}.'
          : 'Invites sent to ${players.length} players.');
    }
  }

  /// Abre "Your matches" e rola até lá (para responder a um convite).
  void _showYourMatches() {
    if (_controller.isSearchActive) _clearSearch();
    _matches.setSectionExpanded(true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _matchesSectionKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          alignment: 0.1,
        );
      }
    });
  }

  /// Rótulo do botão bloqueado quando já há partida com o jogador
  /// (ou null se ele pode ser desafiado).
  String? _lockedLabel(MatchmakingPlayer player, PlayerMatchRelation relation) {
    switch (relation) {
      case PlayerMatchRelation.inviteSent:
        return 'Invite sent';
      case PlayerMatchRelation.scheduled:
        return 'Match scheduled';
      case PlayerMatchRelation.playing:
        return 'Playing with you';
      case PlayerMatchRelation.atTable:
        return 'At your table';
      case PlayerMatchRelation.inviteReceived:
        return null; // tratado à parte: botão "Respond"
      case PlayerMatchRelation.none:
        if (player.inMatch) return 'In a match';
        if (_matches.isPlayingNow) return 'Finish your match first';
        return null;
    }
  }

  /// Cartão de jogador com a ação certa para o formato escolhido
  /// e para a relação que já tenho com ele.
  Widget _playerCard(
    MatchmakingPlayer player, {
    required String origin,
    bool highlighted = false,
  }) {
    final relation = _matches.relationWith(player.id);

    if (relation == PlayerMatchRelation.inviteReceived) {
      return MatchmakingPlayerCard(
        player: player,
        controller: _controller,
        isHighlighted: highlighted,
        challengeLabel: 'Respond to invite',
        challengeIcon: Icons.mark_email_unread_outlined,
        onChallenge: _showYourMatches,
      );
    }

    final locked = _lockedLabel(player, relation);
    if (locked != null) {
      return MatchmakingPlayerCard(
        player: player,
        controller: _controller,
        isHighlighted: highlighted,
        challengeLabel: locked,
        onChallenge: null,
      );
    }

    final format = _controller.selectedFormat;

    // Formato multiplayer (ex.: Commander): monta a mesa em vez de desafiar.
    if (format != null && format.isMultiplayer) {
      final atTable = _matches.isAtTable(player.id);
      return MatchmakingPlayerCard(
        player: player,
        controller: _controller,
        isHighlighted: highlighted,
        challengeLabel: atTable ? 'At the table' : 'Add to table',
        challengeIcon: Icons.group_add_outlined,
        challengeSelected: atTable,
        onChallenge: () {
          final ok = _matches.toggleTablePlayer(
            player,
            maxPlayers: format.maxPlayers,
            origin: origin,
          );
          if (!ok) _snack('${format.name} allows up to ${format.maxPlayers} players.');
        },
      );
    }

    return MatchmakingPlayerCard(
      player: player,
      controller: _controller,
      isHighlighted: highlighted,
      onChallenge: () => _openChallenge([player], origin),
    );
  }

  Widget _tableBar() {
    final format = _controller.selectedFormat;
    if (format == null || !format.isMultiplayer) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TableBar(
        controller: _matches,
        format: format,
        onSendInvites: () =>
            _openChallenge(_matches.tablePlayers, _matches.tableOrigin),
      ),
    );
  }

  // --- QR code (partida presencial) --------------------------------------

  Future<void> _showQr() async {
    final prefs = _controller.preferences;
    await _controller.loadFormats();
    if (!mounted) return;
    final choice = await showQrFormatSheet(
      context: context,
      formats: _controller.formatsForGame(prefs.gameId),
      initialFormatId: prefs.formatId,
      initialStyle: prefs.playStyle,
    );
    if (choice == null || !mounted) return;

    final result = await _matches.createQrMatch(
      formatId: choice.formatId,
      playStyle: choice.playStyle,
    );
    if (!mounted) return;
    final qr = result.qr;
    if (qr == null) {
      _snack(result.error ?? 'Could not create the QR.');
      return;
    }
    final started = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(builder: (_) => QrHostScreen(initialCode: qr)),
    );
    if (started == true && mounted) _snack('Match started. Good luck!');
  }

  Future<void> _scanQr() async {
    final message = await Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(builder: (_) => const QrScanScreen()),
    );
    if (message != null && mounted) _snack(message);
  }

  Widget _loading() => const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );

  // --- Resultados da busca por nome/@username ---
  Widget _buildSearchResults() {
    if (_controller.isSearching) return _loading();

    final clean = _controller.searchQuery.trim().replaceFirst(RegExp(r'^@+'), '');
    if (clean.length < 2) {
      return _infoBox(
        icon: Icons.search_rounded,
        title: 'Keep typing',
        message: 'Type at least 2 letters of the name or @username.',
      );
    }
    if (_controller.searchError != null) {
      return _infoBox(
        icon: Icons.error_outline_rounded,
        title: 'Search failed',
        message: _controller.searchError!,
      );
    }
    if (_controller.searchResults.isEmpty) {
      return _infoBox(
        icon: Icons.person_search_rounded,
        title: 'No players found',
        message: 'Check the spelling, or ask them for their @username.',
      );
    }
    return PlayersSection(
      title: 'PLAYERS · ${_controller.searchResults.length}',
      cards: _controller.searchResults
          .map((p) => _playerCard(p, origin: 'SEARCH'))
          .toList(),
    );
  }

  // --- Lista de jogadores disponíveis perto ---
  Widget _buildCandidates() {
    if (_controller.isLoadingCandidates) return _loading();

    if (!_controller.hasSearchedCandidates) {
      return _infoBox(
        icon: Icons.bolt_rounded,
        title: 'Ready to play?',
        message:
            'Tap "Find players" below to see who is Online or Available to Play near you, '
            'using the filters above.',
      );
    }
    if (_controller.needsLocation) {
      return _infoBox(
        icon: Icons.location_off_outlined,
        title: 'Share your location first',
        message:
            'Only players who share their approximate location can see each other. '
            'Turn on "Available to play" in Discover and try again.',
      );
    }
    if (_controller.candidatesError != null) {
      return _infoBox(
        icon: Icons.error_outline_rounded,
        title: 'Could not load players',
        message: _controller.candidatesError!,
        action: TextButton(
          onPressed: _controller.findCandidates,
          child: const Text('Try again'),
        ),
      );
    }
    if (_controller.candidates.isEmpty) {
      return _infoBox(
        icon: Icons.groups_outlined,
        title: 'No one available right now',
        message: 'Try a bigger distance, another play style or another format.',
      );
    }

    // Quem já tem partida comigo não entra no Strong match e vai para o fim.
    bool related(MatchmakingPlayer p) =>
        _matches.relationWith(p.id) != PlayerMatchRelation.none;
    final free = _controller.candidates.where((p) => !related(p)).toList();
    final relatedPlayers = _controller.candidates.where(related).toList();

    final best = free.firstOrNull;
    final strong = (best != null && (best.fit ?? 0) >= 70 && !_matches.isPlayingNow)
        ? best
        : null;
    final others = [
      ...free.where((p) => p.id != strong?.id),
      ...relatedPlayers,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (strong != null) ...[
          StrongMatchCard(
            card: _playerCard(strong, origin: 'CHALLENGE', highlighted: true),
          ),
          const SizedBox(height: 18),
        ],
        if (others.isNotEmpty)
          PlayersSection(
            title: strong == null
                ? 'AVAILABLE PLAYERS · ${others.length}'
                : 'MORE PLAYERS · ${others.length}',
            cards: others
                .map((p) => _playerCard(p, origin: 'CHALLENGE'))
                .toList(),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_controller, _matches]),
      builder: (context, _) {
        final searching = _controller.isSearchActive;

        return RefreshIndicator(
          onRefresh: () async {
            await _matches.refresh();
            if (searching) {
              _controller.onSearchChanged(_controller.searchQuery);
            } else {
              await _controller.findCandidates();
            }
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Center(
              child: ConstrainedBox(
                // Em ecrãs largos o conteúdo não estica além de uma largura legível.
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MatchmakingHeader(onSettingsTap: _openSettings),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: CommunitySearchPill(
                        controller: _searchController,
                        hintText: 'Search players by name or @username',
                        onChanged: _controller.onSearchChanged,
                      ),
                    ),
                    if (searching) ...[
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Clear search',
                        onPressed: _clearSearch,
                        icon: const Icon(Icons.close_rounded,
                            color: AppColors.textSecondary),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                if (searching) ...[
                  _tableBar(),
                  _buildSearchResults(),
                ] else ...[
                  MatchmakingStatusBanner(
                    controller: _controller,
                    onEditGame: _openGameFormat,
                  ),
                  const SizedBox(height: 12),
                  MatchmakingFiltersBar(controller: _controller),
                  const SizedBox(height: 16),
                  InPersonCard(onShowQr: _showQr, onScanQr: _scanQr),
                  const SizedBox(height: 16),
                  KeyedSubtree(
                    key: _matchesSectionKey,
                    child: ActiveMatchesSection(controller: _matches),
                  ),
                  _tableBar(),
                  _buildCandidates(),
                  const SizedBox(height: 16),
                  // Botão no fim da lista, como no mockup.
                  MatchmakingActionButton(
                    label: _controller.hasSearchedCandidates
                        ? 'Refresh players'
                        : 'Find players',
                    isLoading: _controller.isLoadingCandidates,
                    onPressed: _controller.findCandidates,
                  ),
                ],
                const SizedBox(height: 14),
                const Center(
                  child: Text(
                    'Only your games, play style and approximate distance are shared.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
                  ),
                ),
              ],
            ),
              ),
            ),
          ),
        );
      },
    );
  }
}
