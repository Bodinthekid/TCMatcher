// Cartão com a data e hora de um torneio.
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class TournamentDateTimeCard extends StatelessWidget {
  final String label;
  final DateTime dateTime;
  final VoidCallback onTap;

  const TournamentDateTimeCard({
    super.key,
    required this.label,
    required this.dateTime,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    String p(int n) => n.toString().padLeft(2, '0');
    final formatted = '${p(dateTime.day)}/${p(dateTime.month)}/${dateTime.year} ${p(dateTime.hour)}:${p(dateTime.minute)}';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                const SizedBox(height: 4),
                Text(formatted, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
              ],
            ),
            const Icon(Icons.calendar_today, color: AppColors.primaryPurple, size: 20),
          ],
        ),
      ),
    );
  }
}
