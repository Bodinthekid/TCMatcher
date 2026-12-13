import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../shared/fit_label.dart';

/// Cartão "Playing in person?": mostrar o meu QR ou ler o QR de outra pessoa.
class InPersonCard extends StatelessWidget {
  final VoidCallback onShowQr;
  final VoidCallback onScanQr;

  const InPersonCard({super.key, required this.onShowQr, required this.onScanQr});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.qr_code_2_rounded, color: AppColors.accentCyan, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Playing in person?',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'One player shows the QR, the others scan it. The match starts right away.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: ElevatedButton(
                    onPressed: onShowQr,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryPurple,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const FitLabel('Show QR', icon: Icons.qr_code_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: OutlinedButton(
                    onPressed: onScanQr,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.cardBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const FitLabel('Scan QR', icon: Icons.qr_code_scanner_rounded),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
