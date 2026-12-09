import 'package:flutter/material.dart';

import '../../../data/mock_player_profiles.dart';
import '../../profile/profile_match_log_card.dart';

/// Ecrã de demonstração "Profile": o cartão de histórico do perfil real
/// ([ProfileMatchLogCard]) com os mesmos dados fictícios da app, tal como
/// aparece quando o perfil é deslocado até às abas.
class ProfileMock extends StatelessWidget {
  const ProfileMock({super.key});

  @override
  Widget build(BuildContext context) => const Stack(
    children: [
      // Botão de menu da AppBar do perfil (Icons.menu_rounded, 28).
      Positioned(
        right: 28,
        top: 66,
        child: Icon(Icons.menu_rounded, color: Colors.white, size: 28),
      ),
      Positioned(
        left: 20,
        right: 20,
        top: 112,
        child: ProfileMatchLogCard(
          profileData: MockPlayerProfiles.currentUserFallback,
        ),
      ),
    ],
  );
}
