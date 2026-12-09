import 'package:flutter/material.dart';

import '../models/tutorial_step.dart';

/// Passos do tutorial de onboarding (Figma: "TCMatcher · Tutorial de
/// onboarding (Login)"). Seguem a ordem das abas da app (Discover, Matches,
/// Community, Events, Profile) e o índice de cada passo coincide com o ecrã de
/// demonstração correspondente. O texto está em inglês, como o resto da app.
///
/// Os destaques (`highlights`) estão em coordenadas do palco de 393x852 e
/// assentam nos ecrãs reais da app (ver `TutorialMockScreen`).
const List<TutorialStep> tutorialSteps = [
  TutorialStep(
    tab: 'Discover',
    title: 'Find players near you',
    body: 'Search by name or store, filter by game and see on the map and in the list who is ready to play around you.',
    highlights: [
      Rect.fromLTWH(24, 83, 345, 60),
      Rect.fromLTWH(12, 429, 369, 326),
    ],
    highlightRadii: [31, 24],
    cardTop: 152,
  ),
  TutorialStep(
    tab: 'Matches',
    title: 'Set up a match in seconds',
    body: 'Go available, then set the distance, start time and play style. We show you the players that fit best.',
    highlights: [
      Rect.fromLTWH(12, 84, 369, 341),
      Rect.fromLTWH(12, 429, 369, 118),
    ],
    highlightRadii: [26, 22],
    cardTop: 592,
    cardAtBottom: true,
  ),
  TutorialStep(
    tab: 'Community',
    title: 'Chat with your community',
    body: 'Join your favourite stores for channels and news, and message players directly to arrange a game.',
    highlights: [
      Rect.fromLTWH(2, 64, 66, 376),
      Rect.fromLTWH(74, 252, 307, 200),
    ],
    highlightRadii: [22, 20],
    cardTop: 592,
    cardAtBottom: true,
  ),
  TutorialStep(
    tab: 'Events',
    title: 'Play in store tournaments',
    body: 'Browse tournaments and casual games near you and join in one tap. Use + to create your own event.',
    highlights: [
      Rect.fromLTWH(12, 462, 369, 175),
      Rect.fromLTWH(311, 673, 76, 76),
    ],
    highlightRadii: [24, 24],
    cardTop: 52,
  ),
  TutorialStep(
    tab: 'Profile',
    title: 'Track your progress',
    body: 'After each match, log the result. Your profile keeps your weekly stats and full match history.',
    highlights: [Rect.fromLTWH(12, 104, 369, 460)],
    highlightRadii: [28],
    cardTop: 592,
    cardAtBottom: true,
  ),
];

/// Resumo do ecrã final ("You're all set!").
const List<TutorialSummaryItem> tutorialSummaryItems = [
  TutorialSummaryItem(
    icon: Icons.people_outline,
    title: 'Discover',
    subtitle: 'Players ready near you',
  ),
  TutorialSummaryItem(
    icon: Icons.bolt,
    title: 'Matches',
    subtitle: 'Set up a game your way',
  ),
  TutorialSummaryItem(
    icon: Icons.forum_outlined,
    title: 'Community',
    subtitle: 'Store channels and direct messages',
  ),
  TutorialSummaryItem(
    icon: Icons.calendar_today_outlined,
    title: 'Events',
    subtitle: 'Store tournaments and casual games',
  ),
  TutorialSummaryItem(
    icon: Icons.person_outline,
    title: 'Profile',
    subtitle: 'Results and stats',
  ),
];
