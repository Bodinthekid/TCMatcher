import 'package:flutter/material.dart';

import '../models/tutorial_step.dart';

/// Passos do tutorial de onboarding (Figma: "TCMatcher · Tutorial de
/// onboarding (Login)"). Seguem a ordem das abas da app (Discover, Matches,
/// Community, Events, Profile) e o índice de cada passo coincide com o ecrã de
/// demonstração correspondente. O texto está em inglês, como o resto da app.
const List<TutorialStep> tutorialSteps = [
  TutorialStep(
    tab: 'Discover',
    title: 'Find players near you',
    body: 'Filter by your game and see on the map who is ready to play around you, with distance and skill level.',
    highlights: [Rect.fromLTWH(12, 194, 369, 362)],
    highlightRadii: [22],
    cardTop: 592,
    cardAtBottom: true,
  ),
  TutorialStep(
    tab: 'Matches',
    title: 'Set up a match in seconds',
    body: 'Go available, pick the game, distance, time and style, then tap Find match to see who fits you.',
    highlights: [
      Rect.fromLTWH(12, 126, 369, 152),
      Rect.fromLTWH(12, 648, 369, 70),
    ],
    highlightRadii: [26, 22],
    cardTop: 340,
  ),
  TutorialStep(
    tab: 'Community',
    title: 'Chat with your community',
    body: 'Join your favourite stores for channels and news, and message players directly to arrange a game.',
    highlights: [
      Rect.fromLTWH(2, 66, 66, 372),
      Rect.fromLTWH(74, 262, 307, 196),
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
      Rect.fromLTWH(12, 432, 369, 166),
      Rect.fromLTWH(305, 684, 76, 76),
    ],
    highlightRadii: [24, 24],
    cardTop: 56,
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
