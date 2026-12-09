import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

/// Exibe o nome do jogador e o contador clicável de `Connections`
/// sem o ícone de seta lateral (`chevron_right_rounded`).
class ProfileUserStats extends StatelessWidget {
  final String name;
  final int connectionsCount;
  final VoidCallback? onConnectionsTap;

  const ProfileUserStats({
    super.key,
    required this.name,
    required this.connectionsCount,
    this.onConnectionsTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Nome do jogador no topo do bloco de estatísticas.
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        // Área clicável com número de conexões e rótulo "Connections".
        InkWell(
          onTap: onConnectionsTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$connectionsCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'Connections',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}