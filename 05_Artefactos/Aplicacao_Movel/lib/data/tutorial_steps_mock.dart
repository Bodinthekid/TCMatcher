import 'package:flutter/material.dart';

import '../models/tutorial_step.dart';

/// Passos do tutorial de onboarding (Figma: "TCMatcher · Tutorial de
/// onboarding (Login)"). O índice de cada passo coincide com o ecrã de
/// demonstração correspondente (Descobrir, Partidas, Eventos, Perfil).
const List<TutorialStep> tutorialSteps = [
  TutorialStep(
    tab: 'Descobrir',
    title: 'Encontra jogadores perto de ti',
    body: 'Filtra pelo teu jogo e vê no mapa quem está pronto para jogar à tua volta, com a distância e o nível de cada um.',
    highlights: [Rect.fromLTWH(12, 194, 369, 362)],
    highlightRadii: [22],
    cardTop: 592,
    cardAtBottom: true,
  ),
  TutorialStep(
    tab: 'Partidas',
    title: 'Marca um jogo em segundos',
    body: 'Fica disponível, escolhe o jogo, a distância, a hora e o estilo, e toca em Procurar jogo para veres quem encaixa contigo.',
    highlights: [
      Rect.fromLTWH(12, 126, 369, 152),
      Rect.fromLTWH(12, 648, 369, 70),
    ],
    highlightRadii: [26, 22],
    cardTop: 340,
  ),
  TutorialStep(
    tab: 'Eventos',
    title: 'Joga nos torneios das lojas',
    body: 'Vê os torneios e jogos casuais perto de ti e inscreve-te num toque. Com o + crias o teu próprio evento.',
    highlights: [
      Rect.fromLTWH(12, 432, 369, 166),
      Rect.fromLTWH(305, 684, 76, 76),
    ],
    highlightRadii: [24, 24],
    cardTop: 56,
  ),
  TutorialStep(
    tab: 'Perfil',
    title: 'Acompanha a tua evolução',
    body: 'Depois de cada partida regista o resultado. No perfil ficam o teu histórico, a taxa de vitórias e o fair play.',
    highlights: [Rect.fromLTWH(12, 52, 369, 448)],
    highlightRadii: [28],
    cardTop: 592,
    cardAtBottom: true,
  ),
];

/// Resumo do ecrã "Tudo pronto!".
const List<TutorialSummaryItem> tutorialSummaryItems = [
  TutorialSummaryItem(
    icon: Icons.people_outline,
    title: 'Descobrir',
    subtitle: 'Jogadores prontos perto de ti',
  ),
  TutorialSummaryItem(
    icon: Icons.bolt,
    title: 'Partidas',
    subtitle: 'Marcar um jogo à tua medida',
  ),
  TutorialSummaryItem(
    icon: Icons.calendar_today_outlined,
    title: 'Eventos',
    subtitle: 'Torneios e jogos das lojas',
  ),
  TutorialSummaryItem(
    icon: Icons.person_outline,
    title: 'Perfil',
    subtitle: 'Resultados e estatísticas',
  ),
];
