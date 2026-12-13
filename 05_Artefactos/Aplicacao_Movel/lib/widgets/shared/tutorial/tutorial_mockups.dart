import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../controllers/player/matchmaking_controller.dart';
import '../../../controllers/shared/events_controller.dart';
import '../../../models/player/matchmaking_models.dart';
import '../../../models/player/nearby_player_model.dart';
import '../../../models/player/player_community_models.dart';
import '../../../models/player/player_profile_data.dart';
import '../../../models/player/player_stats_models.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/game_visuals.dart';
import '../../player/community/dm_chat_header.dart';
import '../../player/community/dm_input_bar.dart';
import '../../player/community/dm_message_row.dart';
import '../../player/community/community_search_pill.dart';
import '../../player/discover/discover_nearby_players_sheet.dart';
import '../../player/discover/discover_top_panel.dart';
import '../../player/matchmaking/in_person_card.dart';
import '../../player/matchmaking/matchmaking_filters_bar.dart';
import '../../player/matchmaking/matchmaking_header.dart';
import '../../player/matchmaking/matchmaking_player_card.dart';
import '../../player/matchmaking/matchmaking_status_banner.dart';
import '../../player/matchmaking/players_section.dart';
import '../../player/matchmaking/strong_match_card.dart';
import '../../player/profile/profile_favorite_games.dart';
import '../../player/profile/profile_header_body.dart';
import '../../player/profile/profile_match_log_card.dart';
import '../app_bottom_nav_bar.dart';
import '../events/event_list_item.dart';
import '../events/events_search_filter_row.dart';
import '../fit_label.dart';
import '../shared_widgets.dart';

// ===========================================================================
// Moldura: desenha um ecrã REAL do app num "telemóvel" pequeno.
// O ecrã é montado no tamanho de um telemóvel (384 x 800, a largura de design
// do app) e depois reduzido com FittedBox. Os toques ficam desligados.
// ===========================================================================

const double _kPhoneWidth = 384;
const double _kPhoneHeight = 800;

const List<AppBottomNavItem> _kNavItems = [
  AppBottomNavItem(icon: Icons.people_outline, label: 'Discover', iconSize: 22),
  AppBottomNavItem(icon: Icons.bolt, label: 'Matches', iconSize: 22),
  AppBottomNavItem(icon: Icons.forum_outlined, label: 'Community', iconSize: 21),
  AppBottomNavItem(icon: Icons.calendar_today_outlined, label: 'Events', iconSize: 20),
  AppBottomNavItem(icon: Icons.person_outline, label: 'Profile', iconSize: 22),
];

class TutorialPhonePreview extends StatelessWidget {
  final Widget screen;

  /// Aba ativa na barra inferior (null = ecrã sem barra, ex.: QR).
  final int? navIndex;

  const TutorialPhonePreview({super.key, required this.screen, this.navIndex});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context).copyWith(
      size: const Size(_kPhoneWidth, _kPhoneHeight),
      padding: const EdgeInsets.only(top: 24),
      viewPadding: const EdgeInsets.only(top: 24),
      viewInsets: EdgeInsets.zero,
      textScaler: TextScaler.noScaling,
    );

    return FittedBox(
      fit: BoxFit.contain,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF05040A),
          borderRadius: BorderRadius.circular(52),
          border: Border.all(color: AppColors.cardBorder, width: 3),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryPurple.withValues(alpha: 0.28),
              blurRadius: 60,
              spreadRadius: 4,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(42),
          child: SizedBox(
            width: _kPhoneWidth,
            height: _kPhoneHeight,
            child: MediaQuery(
              data: media,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Material(
                    color: AppColors.background,
                    child: Column(
                      children: [
                        Expanded(child: ClipRect(child: screen)),
                        if (navIndex != null)
                          AppBottomNavBar(
                            currentIndex: navIndex!,
                            onTap: (_) {},
                            items: _kNavItems,
                            selectedColor: AppColors.primaryPurple,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet (igual ao showModalBottomSheet do app) por cima de um ecrã escurecido.
class _SheetOverScreen extends StatelessWidget {
  final Widget background;
  final Widget sheet;

  const _SheetOverScreen({required this.background, required this.sheet});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: background),
        Positioned.fill(child: Container(color: Colors.black54)),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: sheet,
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// Dados de exemplo
// ===========================================================================

const _kMagic = MatchmakingGame(id: 1, name: 'Magic: The Gathering');
const _kPokemon = MatchmakingGame(id: 2, name: 'Pokémon');
const _kOnePiece = MatchmakingGame(id: 3, name: 'One Piece');

const _kCandidates = [
  MatchmakingPlayer(
    id: 900001,
    name: 'Jordan Reyes',
    username: 'jordanplays',
    avatarUrl: null,
    presenceStatusId: 2,
    presenceLabel: 'Available to Play',
    playStyle: 'casual',
    games: [_kMagic, _kPokemon],
    isConnection: true,
    inMatch: false,
    distanceMeters: 1000,
    fit: 92,
  ),
  MatchmakingPlayer(
    id: 900002,
    name: 'Maya Chen',
    username: 'mayacards',
    avatarUrl: null,
    presenceStatusId: 2,
    presenceLabel: 'Available to Play',
    playStyle: 'casual',
    games: [_kMagic],
    isConnection: false,
    inMatch: false,
    distanceMeters: 2500,
    fit: 81,
  ),
  MatchmakingPlayer(
    id: 900003,
    name: 'Eli Santos',
    username: 'eli_tcg',
    avatarUrl: null,
    presenceStatusId: 1,
    presenceLabel: 'Online',
    playStyle: 'any',
    games: [_kMagic, _kOnePiece],
    isConnection: false,
    inMatch: false,
    distanceMeters: 4000,
    fit: 74,
  ),
];

const _kStandard = GameFormat(
  id: 1,
  gameId: 1,
  gameName: 'Magic: The Gathering',
  code: 'STANDARD',
  name: 'Standard',
  minPlayers: 2,
  maxPlayers: 2,
);

/// Controller só para a pré-visualização: mostra jogo, formato e candidatos
/// de exemplo sem chamar o servidor.
class _PreviewMatchmakingController extends MatchmakingController {
  @override
  String get selectedGameName => 'Magic: The Gathering';
  @override
  GameFormat? get selectedFormat => _kStandard;
  @override
  List<MatchmakingPlayer> get candidates => _kCandidates;
  @override
  bool get hasSearchedCandidates => true;
  @override
  bool get isLoadingCandidates => false;
  @override
  bool get needsLocation => false;
}

// ===========================================================================
// 1. Boas-vindas
// ===========================================================================

class TutorialWelcomeMock extends StatelessWidget {
  const TutorialWelcomeMock({super.key});

  @override
  Widget build(BuildContext context) {
    // Mesmos ícones e cores dos jogos usados no resto do app (GameVisuals)
    const gameIds = [1, 2, 3, 4];
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 240,
        height: 300,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 130,
              height: 130,
              errorBuilder: (_, _, _) => const Icon(Icons.style_rounded,
                  size: 90, color: AppColors.primaryPurple),
            ),
            const SizedBox(height: 22),
            Wrap(
              spacing: 12,
              children: [
                for (final id in gameIds)
                  Builder(builder: (_) {
                    final v = GameVisuals.of(id);
                    return Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: v.color.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(color: v.color.withValues(alpha: 0.45)),
                      ),
                      child: Icon(v.icon, color: v.color, size: 22),
                    );
                  }),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// 2. Discover (painel de topo e lista "Nearby Players" reais)
// ===========================================================================

class TutorialDiscoverMock extends StatefulWidget {
  const TutorialDiscoverMock({super.key});

  @override
  State<TutorialDiscoverMock> createState() => _TutorialDiscoverMockState();
}

class _TutorialDiscoverMockState extends State<TutorialDiscoverMock> {
  final _focus = FocusNode();
  final _sheet = DraggableScrollableController();

  static const _players = [
    NearbyPlayerModel(
      id: '900001', userId: 900001, name: 'Jordan Reyes', avatarUrl: null,
      lat: 1, lon: 1, distanceMeters: 1000, isReady: true, game: 'magic',
    ),
    NearbyPlayerModel(
      id: '900002', userId: 900002, name: 'Maya Chen', avatarUrl: null,
      lat: 1, lon: 1, distanceMeters: 1500, isReady: true, game: 'pokemon',
    ),
    NearbyPlayerModel(
      id: '900003', userId: 900003, name: 'Eli Santos', avatarUrl: null,
      lat: 1, lon: 1, distanceMeters: 2500, isReady: false, game: 'one piece',
    ),
  ];

  @override
  void dispose() {
    _focus.dispose();
    _sheet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(child: _MapReplica()),
        DiscoverTopPanel(
          searchFocusNode: _focus,
          isTopExpanded: true,
          selectedGameFilters: const {0},
          availableToPlay: true,
          onToggleTopPanel: () {},
          onNotificationsTap: () {},
          onFilterSelected: (_) {},
          onAvailableToPlayChanged: (_) {},
        ),
        DiscoverNearbyPlayersSheet(
          controller: _sheet,
          initialChildSize: 0.42,
          minChildSize: 0.13,
          maxChildSize: 0.42,
          snapSizes: const [],
          isSheetExpanded: true,
          paddingBottom: 0,
          onToggleSheet: () {},
          players: _players,
        ),
      ],
    );
  }
}

/// Imitação do mapa escuro do Discover (o Google Maps não corre aqui).
class _MapReplica extends StatelessWidget {
  const _MapReplica();

  @override
  Widget build(BuildContext context) {
    const road = Color(0xFF2A2840);
    const roadSmall = Color(0xFF1F1D30);

    Widget hRoad(double top, double h, Color c) =>
        Positioned(left: 0, right: 0, top: top, child: Container(height: h, color: c));
    Widget vRoad(double left, double w, Color c) =>
        Positioned(top: 0, bottom: 0, left: left, child: Container(width: w, color: c));
    Widget pin(double left, double top, Color status) => Positioned(
          left: left,
          top: top,
          child: UserAvatar(imageUrl: null, size: 42, statusColor: status),
        );

    return Container(
      color: const Color(0xFF12111C),
      child: Stack(
        children: [
          // parque e rio
          Positioned(
            left: 230, top: 300, width: 150, height: 110,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF132219),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          Positioned(
            left: -40, top: 420, width: 260, height: 60,
            child: Transform.rotate(
              angle: -0.25,
              child: Container(color: const Color(0xFF0E1828)),
            ),
          ),
          hRoad(255, 9, road),
          hRoad(345, 5, roadSmall),
          hRoad(470, 7, road),
          vRoad(95, 9, road),
          vRoad(210, 5, roadSmall),
          vRoad(300, 7, road),
          pin(40, 290, AppColors.statusAvailable),
          pin(240, 230, AppColors.statusAvailable),
          pin(320, 380, AppColors.statusOnline),
          Positioned(
            left: 140,
            top: 395,
            child: Image.asset(
              'assets/icons/store_marker.png',
              width: 38,
              errorBuilder: (_, _, _) => const Icon(Icons.storefront_rounded,
                  color: AppColors.primaryPurple, size: 32),
            ),
          ),
          // eu
          Positioned(
            left: 170,
            top: 300,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: const Color(0xFF4285F4),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4285F4).withValues(alpha: 0.35),
                    blurRadius: 0,
                    spreadRadius: 14,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// 3. Matchmaking (cabeçalho, filtros e cartões de jogador reais)
// ===========================================================================

class TutorialMatchmakingMock extends StatefulWidget {
  const TutorialMatchmakingMock({super.key});

  @override
  State<TutorialMatchmakingMock> createState() => _TutorialMatchmakingMockState();
}

class _TutorialMatchmakingMockState extends State<TutorialMatchmakingMock> {
  final _controller = _PreviewMatchmakingController();
  final _search = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _MatchmakingScreenReplica(
        controller: _controller,
        search: _search,
      );
}

/// Mesma ordem do ecrã real (matchmaking_screen.dart).
class _MatchmakingScreenReplica extends StatelessWidget {
  final MatchmakingController controller;
  final TextEditingController search;
  final bool showInPerson;

  const _MatchmakingScreenReplica({
    required this.controller,
    required this.search,
    this.showInPerson = false,
  });

  @override
  Widget build(BuildContext context) {
    final players = controller.candidates;
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MatchmakingHeader(onSettingsTap: () {}),
            const SizedBox(height: 16),
            CommunitySearchPill(
              controller: search,
              hintText: 'Search players by name or @username',
              onChanged: (_) {},
            ),
            const SizedBox(height: 16),
            MatchmakingStatusBanner(controller: controller, onEditGame: () {}),
            const SizedBox(height: 12),
            MatchmakingFiltersBar(controller: controller),
            const SizedBox(height: 16),
            if (showInPerson) ...[
              InPersonCard(onShowQr: () {}, onScanQr: () {}),
              const SizedBox(height: 16),
            ],
            StrongMatchCard(
              card: MatchmakingPlayerCard(
                player: players.first,
                controller: controller,
                isHighlighted: true,
                onChallenge: () {},
              ),
            ),
            const SizedBox(height: 18),
            PlayersSection(
              title: 'MORE PLAYERS · ${players.length - 1}',
              cards: [
                for (final p in players.skip(1))
                  MatchmakingPlayerCard(player: p, controller: controller, onChallenge: () {}),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// 4. Partida presencial: ecrã "Start in person" (qr_host_screen.dart)
// ===========================================================================

class TutorialQrMock extends StatelessWidget {
  const TutorialQrMock({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: Colors.white,
        leading: IconButton(onPressed: () {}, icon: const BackButtonIcon()),
        title: const Text('Start in person'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          children: [
            const Text(
              'Magic: The Gathering · Standard',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Ask your opponent to tap "Scan QR". The match starts as soon as they scan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: QrImageView(
                data: 'tcmatcher:join:tutorial-preview',
                version: QrVersions.auto,
                size: 238,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            const Text('New code in 1:47',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
            const SizedBox(height: 20),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'PLAYERS · 1/2',
                style: TextStyle(
                  color: AppColors.accentCyan,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: UserAvatar(imageUrl: null, size: 36, statusColor: AppColors.statusOnline),
              title: Text('You',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              trailing: Icon(Icons.check_circle_rounded, color: AppColors.statusOnline, size: 20),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Waiting for players to scan…',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: () {},
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.errorRed,
                        side: const BorderSide(color: AppColors.errorRed),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const FitLabel('Cancel'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryPurple,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.surfaceLight,
                        disabledForegroundColor: AppColors.textMuted,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const FitLabel('Start match', icon: Icons.play_arrow_rounded),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Ecrã Matches com o cartão "Playing in person?" à vista (fundo das folhas).
class _MatchesBackground extends StatefulWidget {
  const _MatchesBackground();

  @override
  State<_MatchesBackground> createState() => _MatchesBackgroundState();
}

class _MatchesBackgroundState extends State<_MatchesBackground> {
  final _controller = _PreviewMatchmakingController();
  final _search = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _MatchmakingScreenReplica(
        controller: _controller,
        search: _search,
        showInPerson: true,
      );
}

// ===========================================================================
// 5. Confirmar resultado (confirm_match_result_sheet.dart)
// ===========================================================================

Widget _choiceTile({
  required String title,
  String? subtitle,
  Widget? leading,
  required bool selected,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
        // Material próprio: a cor e o efeito de toque da ListTile ficam visíveis
        type: MaterialType.transparency,
        child: ListTile(
      onTap: () {},
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: selected ? AppColors.accentCyan : AppColors.cardBorder),
      ),
      tileColor: AppColors.background,
      leading: leading,
      title: Text(title,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      trailing: Icon(
        selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
        color: selected ? AppColors.accentCyan : AppColors.textMuted,
      ),
    ),
      ),
  );
}

class TutorialResultMock extends StatelessWidget {
  const TutorialResultMock({super.key});

  @override
  Widget build(BuildContext context) {
    return _SheetOverScreen(
      background: const _MatchesBackground(),
      sheet: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Confirm Match Winner',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text(
              'Magic: The Gathering · Standard · Both players must pick the same result to update stats.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 6),
            const Row(
              children: [
                Icon(Icons.timer_outlined, color: AppColors.textMuted, size: 14),
                SizedBox(width: 4),
                Expanded(
                  child: Text('23h 40m left to report',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _choiceTile(
              title: 'You (You)',
              subtitle: 'Waiting for vote',
              leading: const UserAvatar(imageUrl: null, size: 36, statusColor: AppColors.textMuted),
              selected: true,
            ),
            _choiceTile(
              title: 'Jordan Reyes',
              subtitle: 'Confirmed vote',
              leading: const UserAvatar(imageUrl: null, size: 36, statusColor: AppColors.statusOnline),
              selected: false,
            ),
            _choiceTile(
              title: 'Draw',
              leading: const CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.surfaceLight,
                child: Icon(Icons.handshake_outlined, color: AppColors.accentCyan, size: 18),
              ),
              selected: false,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Confirm Result', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.exit_to_app_rounded, color: AppColors.errorRed, size: 18),
                label: const Text('Abandon match',
                    style: TextStyle(color: AppColors.errorRed, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// 6. Avaliar oponentes (rate_opponents_sheet.dart)
// ===========================================================================

final _kRateComment = TextEditingController(text: 'Great game, very friendly!');

class TutorialRateMock extends StatelessWidget {
  const TutorialRateMock({super.key});

  @override
  Widget build(BuildContext context) {
    const stars = 4;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.cardBorder),
    );

    return _SheetOverScreen(
      background: const _MatchesBackground(),
      sheet: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Rate your opponents',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                ),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                ),
              ],
            ),
            const Text('Magic: The Gathering · Standard',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
            const SizedBox(height: 14),
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      UserAvatar(imageUrl: null, size: 36, statusColor: AppColors.accentCyan),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text('Jordan Reyes',
                            style: TextStyle(
                                color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700)),
                      ),
                      Text('$stars/5',
                          style: TextStyle(
                              color: AppColors.pokemonGold, fontSize: 13, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('0 ★',
                            style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 8),
                      for (var i = 1; i <= 5; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            i <= stars ? Icons.star_rounded : Icons.star_border_rounded,
                            color: AppColors.pokemonGold,
                            size: 28,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _kRateComment,
                    maxLines: 2,
                    maxLength: 300,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      counterStyle: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: border,
                      enabledBorder: border,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Submit Ratings', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// 7. Comunidade: conversa direta (widgets de DM reais)
// ===========================================================================

class TutorialCommunityMock extends StatefulWidget {
  const TutorialCommunityMock({super.key});

  @override
  State<TutorialCommunityMock> createState() => _TutorialCommunityMockState();
}

class _TutorialCommunityMockState extends State<TutorialCommunityMock> {
  final _input = TextEditingController();

  static const _messages = [
    DirectMessageItem(
      id: '1', senderName: 'Maya Chen', senderAvatar: '', timestamp: '18:02',
      dateGroup: 'Today', text: 'Hey! Up for some Commander tonight?',
    ),
    DirectMessageItem(
      id: '2', senderName: 'You', senderAvatar: '', timestamp: '18:04',
      dateGroup: 'Today', text: "I'm in! Same store as last week?", isMe: true,
    ),
    DirectMessageItem(
      id: '3', senderName: 'Maya Chen', senderAvatar: '', timestamp: '18:05',
      dateGroup: 'Today', text: 'Yes, 8 pm. I will open a table in Matches 👍',
    ),
    DirectMessageItem(
      id: '4', senderName: 'You', senderAvatar: '', timestamp: '18:05',
      dateGroup: 'Today', text: 'Perfect, see you there!', isMe: true,
    ),
  ];

  static const _thread = DirectMessageThread(
    id: '900002',
    playerName: 'Maya Chen',
    username: 'mayacards',
    avatarUrl: '',
    statusColor: AppColors.statusAvailable,
    statusLabel: 'Available to Play',
    favoriteGame: 'Magic: The Gathering',
    lastTime: '18:05',
    messages: _messages,
  );

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          DmChatHeader(thread: _thread, onBack: () {}),
          Expanded(
            child: ListView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [for (final m in _messages) DmMessageRow(item: m)],
            ),
          ),
          DmInputBar(controller: _input, username: 'mayacards', onSend: () {}),
        ],
      ),
    );
  }
}

// ===========================================================================
// 8. Eventos (cartões de torneio reais)
// ===========================================================================

class TutorialEventsMock extends StatefulWidget {
  const TutorialEventsMock({super.key});

  @override
  State<TutorialEventsMock> createState() => _TutorialEventsMockState();
}

class _TutorialEventsMockState extends State<TutorialEventsMock> {
  final _controller = EventsController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Map<String, dynamic> _event({
    required int gameId,
    required String game,
    required String title,
    required String organizer,
    required String place,
    required int days,
    required int hour,
    required int registered,
    required int slots,
  }) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day + days, hour);
    return {
      'game_id': gameId,
      'game_name': game,
      'title': title,
      'organizer_name': organizer,
      'location_name': place,
      'start_time': start.toIso8601String(),
      'registered_count': registered,
      'max_slots': slots,
      'is_private': 0,
    };
  }

  @override
  Widget build(BuildContext context) {
    final events = [
      _event(
        gameId: 1, game: 'Magic', title: 'Friday Night Magic',
        organizer: 'Arena TCG Store', place: 'Rua Augusta 120, Lisboa',
        days: 2, hour: 20, registered: 12, slots: 16,
      ),
      _event(
        gameId: 2, game: 'Pokémon', title: 'Pokémon League Cup',
        organizer: 'Card Kingdom Porto', place: 'Av. dos Aliados 45, Porto',
        days: 6, hour: 15, registered: 20, slots: 24,
      ),
    ];

    return Stack(
      fit: StackFit.expand,
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'STORE & CASUAL EVENTS',
                  style: TextStyle(
                    color: AppColors.accentCyan,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 14),
                EventsSearchFilterRow(
                  controller: _controller,
                  categories: const ['All', 'Public', 'Private'],
                ),
                const SizedBox(height: 16),
                for (final e in events) EventListItem(tournament: e, onTap: () {}),
              ],
            ),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton(
            heroTag: null,
            onPressed: () {},
            backgroundColor: AppColors.primaryPurple,
            foregroundColor: Colors.white,
            child: const Icon(Icons.add_rounded, size: 28),
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// 9. Perfil (cabeçalho, jogos favoritos e histórico reais)
// ===========================================================================

class TutorialProfileMock extends StatelessWidget {
  const TutorialProfileMock({super.key});

  static PlayerProfileData get _profile => const PlayerProfileData(
        key: 'tutorial',
        name: 'You',
        username: 'you',
        avatarUrl: '',
        statusLabel: 'Available to Play',
        statusColor: AppColors.statusAvailable,
        bio: 'Casual Commander enthusiast.',
        followers: 0,
        following: 0,
        favoriteGameIds: {},
        weeklyMatches: 7,
        winRate: 63,
        matches: [
          PlayerMatchData(
            isWin: true,
            opponent: 'vs. Jordan Reyes',
            gameFormat: 'Magic: The Gathering · Standard',
            score: 'Win',
            dateLabel: '2h ago',
          ),
          PlayerMatchData(
            isWin: false,
            isDraw: true,
            opponent: 'vs. Maya Chen',
            gameFormat: 'Pokémon · Standard',
            score: 'Draw',
            dateLabel: 'Yesterday',
          ),
          PlayerMatchData(
            isWin: false,
            opponent: 'vs. Eli Santos',
            gameFormat: 'One Piece · Standard',
            score: 'Loss',
            dateLabel: '3 days ago',
          ),
        ],
        rating: 4.8,
        ratingCount: 23,
        reviews: [],
        tournaments: [],
        allTimeStats: PlayerAllTimeStats(
          overall: StatsLine(matches: 31, wins: 19, losses: 11, draws: 1, winRate: 63),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: ProfileHeaderBody(
                name: profile.name,
                handle: '@you',
                avatarUrl: '',
                bio: profile.bio,
                statusLabel: profile.statusLabel,
                statusColor: profile.statusColor,
                statusBg: AppColors.statusAvailable.withValues(alpha: 0.16),
                connectionsCount: 12,
                isEditable: true,
                onEditProfile: () {},
                onChangeStatus: () {},
              ),
            ),
            const SizedBox(height: 22),
            const ProfileFavoriteGames(gameIds: {'magic', 'pokemon'}),
            const SizedBox(height: 20),
            ProfileMatchLogCard(profileData: profile),
          ],
        ),
      ),
    );
  }
}
