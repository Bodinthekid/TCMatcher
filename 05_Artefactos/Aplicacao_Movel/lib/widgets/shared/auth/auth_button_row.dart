import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

/// [AuthButtonRow]
/// Linha modular de botÃµes de aÃ§Ã£o para os ecrÃ£s de autenticaÃ§Ã£o (ex: Entrar e Registar).
/// Permite alternar dinamicamente a ordem do botÃ£o primÃ¡rio e secundÃ¡rio atravÃ©s da propriedade [primaryFirst].
class AuthButtonRow extends StatelessWidget {
  /// Texto apresentado no botÃ£o principal (destacado)
  final String primaryLabel;
  
  /// AÃ§Ã£o executada ao pressionar o botÃ£o principal
  final VoidCallback onPrimaryTap;
  
  /// Texto apresentado no botÃ£o secundÃ¡rio (contornado)
  final String secondaryLabel;
  
  /// AÃ§Ã£o executada ao pressionar o botÃ£o secundÃ¡rio
  final VoidCallback onSecondaryTap;
  
  /// Define se o botÃ£o principal aparece primeiro (Ã  esquerda) ou em segundo (Ã  direita)
  final bool primaryFirst;

  const AuthButtonRow({
    super.key,
    required this.primaryLabel,
    required this.onPrimaryTap,
    required this.secondaryLabel,
    required this.onSecondaryTap,
    this.primaryFirst = false,
  });

  @override
  Widget build(BuildContext context) {
    // CriaÃ§Ã£o do botÃ£o primÃ¡rio com fundo roxo preenchido
    final primaryBtn = ElevatedButton(
      onPressed: onPrimaryTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryPurple,
        foregroundColor: Colors.white,
        minimumSize: const Size(120, 46),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      child: Text(
        primaryLabel,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    // CriaÃ§Ã£o do botÃ£o secundÃ¡rio com estilo de contorno (OutlinedButton)
    final secondaryBtn = OutlinedButton(
      onPressed: onSecondaryTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: AppColors.primaryPurpleDark,
        minimumSize: const Size(120, 46),
        side: const BorderSide(color: AppColors.cardBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      child: Text(secondaryLabel),
    );

    // [O que acontece aqui]: Retorna uma linha que organiza os botÃµes com base na flag [primaryFirst]
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: primaryFirst
          ? [primaryBtn, const SizedBox(width: 12), secondaryBtn]
          : [secondaryBtn, const SizedBox(width: 12), primaryBtn],
    );
  }
}
