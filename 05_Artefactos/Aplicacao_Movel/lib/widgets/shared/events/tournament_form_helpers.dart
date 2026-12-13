// Funções de apoio aos formulários de torneio (estilo dos campos e escolha de data/hora).
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

export 'tournament_date_time_card.dart';

InputDecoration tournamentInputDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
    filled: true,
    fillColor: const Color(0xFF1E1E1E),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  );
}

Future<DateTime?> pickTournamentDateTime(BuildContext context, DateTime initial) async {
  final darkTheme = ThemeData.dark().copyWith(
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primaryPurple,
      surface: Color(0xFF1E1E1E),
    ),
  );

  final pickedDate = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime.now(),
    lastDate: DateTime.now().add(const Duration(days: 365)),
    builder: (_, child) => Theme(data: darkTheme, child: child!),
  );
  if (pickedDate == null || !context.mounted) return null;

  final pickedTime = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
    builder: (_, child) => Theme(data: darkTheme, child: child!),
  );
  if (pickedTime == null) return null;

  return DateTime(pickedDate.year, pickedDate.month, pickedDate.day, pickedTime.hour, pickedTime.minute);
}
