import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

/// [AccountTypeButton]
/// Widget modular responsÃ¡vel por criar os botÃµes de seleÃ§Ã£o do tipo de conta 
/// (seja Jogador ou Loja) no ecrÃ£ de registo, adaptando o estilo visual 
/// conforme a propriedade [isPrimary].

class AccountTypeButton extends StatelessWidget {
  /// Texto exibido no interior do botÃ£o (ex: 'Player' ou 'Store')
  final String label;
  
  /// FunÃ§Ã£o executada quando o utilizador pressiona o botÃ£o
  final VoidCallback onPressed;
  
  /// Define se o botÃ£o Ã© primÃ¡rio (fundo roxo preenchido) ou secundÃ¡rio (apenas contorno)
  final bool isPrimary;

  const AccountTypeButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isPrimary = true, // Por predefiniÃ§Ã£o, assume o estilo primÃ¡rio
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200, // Largura fixa estipulada para manter a consistÃªncia visual centralizada
      height: 48, // Altura ergonÃ³mica ideal para toque no telemÃ³vel
      child: isPrimary
          ? ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryPurple, // Cor principal roxa do tema
                foregroundColor: Colors.white,            // Cor do texto em branco
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14), // Cantos arredondados padronizados
                ),
              ),
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.primaryPurpleDark, // Cor principal roxa do tema
                foregroundColor: Colors.white,
                side: const BorderSide(color: AppColors.cardBorder), // Contorno cinzento subtil
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
    );
  }
}
