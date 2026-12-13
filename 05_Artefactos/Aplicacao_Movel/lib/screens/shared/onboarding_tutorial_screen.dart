import 'package:flutter/material.dart';
import '../../services/shared/tutorial_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/tutorial/tutorial_mockups.dart';

/// Tutorial de boas-vindas (em inglês) mostrado na primeira entrada no app.
/// Também pode ser aberto em Settings → App Tutorial.
class OnboardingTutorialScreen extends StatefulWidget {
  const OnboardingTutorialScreen({super.key});

  /// Abre o tutorial se ainda não foi visto neste telemóvel.
  static Future<void> showIfFirstTime(BuildContext context) async {
    if (!await TutorialService.shouldShow()) return;
    if (!context.mounted) return;
    await open(context);
  }

  static Future<void> open(BuildContext context) {
    return Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const OnboardingTutorialScreen(),
      ),
    );
  }

  @override
  State<OnboardingTutorialScreen> createState() => _OnboardingTutorialScreenState();
}

class _TutorialPage {
  final Widget mock;
  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final List<String> tips;

  const _TutorialPage({
    required this.mock,
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    this.tips = const [],
  });
}

const _pages = [
  _TutorialPage(
    mock: TutorialWelcomeMock(),
    icon: Icons.waving_hand_rounded,
    color: AppColors.primaryPurple,
    title: 'Welcome to TCMatcher',
    body: 'Find players near you, play Magic, Pokémon, One Piece and Yu-Gi-Oh!, '
        'and join tournaments at local stores.',
    tips: ['Takes less than a minute', 'You can skip at any time'],
  ),
  _TutorialPage(
    mock: TutorialPhonePreview(screen: TutorialDiscoverMock(), navIndex: 0),
    icon: Icons.people_outline,
    color: AppColors.accentCyan,
    title: 'Discover players nearby',
    body: 'The map shows players and stores around you. Turn on '
        '"Available to play" so others can find you.',
    tips: [
      'Your exact location is never shared',
      'Message or challenge from Nearby Players',
    ],
  ),
  _TutorialPage(
    mock: TutorialPhonePreview(screen: TutorialMatchmakingMock(), navIndex: 1),
    icon: Icons.bolt,
    color: AppColors.primaryPurple,
    title: 'Find a match',
    body: 'Choose a game and format in the Matches tab and we suggest the best '
        'opponents. Tap Challenge, or build a Commander table for up to 6 players.',
    tips: [
      'Invites show up in the Matches tab',
      'Each match has its own chat',
    ],
  ),
  _TutorialPage(
    mock: TutorialPhonePreview(screen: TutorialQrMock()),
    icon: Icons.qr_code_2_rounded,
    color: AppColors.accentCyan,
    title: 'Playing in person?',
    body: 'Tap "Show QR" in the Matches tab. Your opponent taps "Scan QR" '
        'and the match starts right away.',
  ),
  _TutorialPage(
    mock: TutorialPhonePreview(screen: TutorialResultMock(), navIndex: 1),
    icon: Icons.emoji_events_outlined,
    color: AppColors.pokemonGold,
    title: 'Confirm the result',
    body: 'After the game, everyone picks who won. The result counts '
        'once players agree, and your stats update automatically.',
    tips: [
      'You have 24 hours to report',
      'Abandoning counts as a loss',
    ],
  ),
  _TutorialPage(
    mock: TutorialPhonePreview(screen: TutorialRateMock(), navIndex: 1),
    icon: Icons.star_rounded,
    color: AppColors.pokemonGold,
    title: 'Rate your opponents',
    body: 'Give each opponent 0 to 5 stars and an optional comment about '
        'their sportsmanship. Ratings appear on their profile.',
    tips: ['You can also rate later from Profile → Matches'],
  ),
  _TutorialPage(
    mock: TutorialPhonePreview(screen: TutorialCommunityMock(), navIndex: 2),
    icon: Icons.forum_outlined,
    color: AppColors.onePieceBlue,
    title: 'Chat with players',
    body: 'Send direct messages, find your connections and join store '
        'communities in the Community tab.',
  ),
  _TutorialPage(
    mock: TutorialPhonePreview(screen: TutorialEventsMock(), navIndex: 3),
    icon: Icons.calendar_today_outlined,
    color: AppColors.accentCyan,
    title: 'Join tournaments',
    body: 'Browse official store events and casual tournaments, sign up in '
        'one tap, or create your own with the + button.',
  ),
  _TutorialPage(
    mock: TutorialPhonePreview(screen: TutorialProfileMock(), navIndex: 4),
    icon: Icons.person_outline,
    color: AppColors.winGreen,
    title: 'Track your progress',
    body: 'Your profile shows your win rate, match history, '
        'tournaments and the reviews you receive.',
    tips: ['Watch this tutorial again in Settings'],
  ),
];

class _OnboardingTutorialScreenState extends State<OnboardingTutorialScreen> {
  final _pageController = PageController();
  int _index = 0;

  bool get _isLast => _index == _pages.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await TutorialService.markSeen();
    if (mounted) Navigator.of(context).pop();
  }

  void _next() {
    if (_isLast) {
      _finish();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  // Volta ao passo anterior (para reler alguma coisa).
  void _back() {
    if (_index == 0) return;
    _pageController.previousPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_index];

    return PopScope(
      canPop: false,
      // botão "voltar" do Android: volta uma página; na primeira, fecha
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_index > 0) {
          _pageController.previousPage(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
        } else {
          _finish();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              // Topo: progresso + Skip
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                child: Row(
                  children: [
                    Text(
                      '${_index + 1} / ${_pages.length}',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    AnimatedOpacity(
                      opacity: _isLast ? 0 : 1,
                      duration: const Duration(milliseconds: 200),
                      child: TextButton(
                        onPressed: _isLast ? null : _finish,
                        child: const Text(
                          'Skip',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Mini-ecrãs (deslizar)
              Expanded(
                flex: 11,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.fromLTRB(28, 12, 28, 8),
                    child: Center(child: _pages[i].mock),
                  ),
                ),
              ),

              // Texto da página atual
              Expanded(
                flex: 8,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: SingleChildScrollView(
                    key: ValueKey(_index),
                    padding: const EdgeInsets.fromLTRB(28, 10, 28, 0),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: page.color.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(page.icon, color: page.color, size: 22),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          page.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          page.body,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14.5,
                            height: 1.4,
                          ),
                        ),
                        if (page.tips.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final tip in page.tips)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.cardBorder),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.check_circle_rounded, size: 13, color: page.color),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          tip,
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // Pontos + botão
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _pages.length; i++)
                          GestureDetector(
                            onTap: () => _pageController.animateToPage(
                              i,
                              duration: const Duration(milliseconds: 320),
                              curve: Curves.easeOutCubic,
                            ),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == _index ? 22 : 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: i == _index ? page.color : AppColors.cardBorder,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Dois botões: Back (passo anterior) e Next / Let's play!
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: OutlinedButton(
                              onPressed: _index == 0 ? null : _back,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                disabledForegroundColor: AppColors.textMuted,
                                side: BorderSide(
                                  color: _index == 0 ? AppColors.cardBorder : AppColors.textSecondary,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Back',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _next,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryPurple,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                _isLast ? "Let's play!" : 'Next',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
