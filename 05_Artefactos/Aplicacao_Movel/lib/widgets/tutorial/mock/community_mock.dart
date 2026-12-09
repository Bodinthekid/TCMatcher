import 'package:flutter/material.dart';

import '../../../screens/player_community_screen.dart';

/// Ecrã de demonstração "Community": o próprio [PlayerCommunityScreen] da app,
/// que já corre com dados fictícios (lojas, canais e mensagens diretas).
class CommunityMock extends StatelessWidget {
  const CommunityMock({super.key});

  @override
  Widget build(BuildContext context) => const PlayerCommunityScreen();
}
