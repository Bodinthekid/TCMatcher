// Item de um menu lateral.
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

class DrawerMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const DrawerMenuItem({
    super.key,
    required this.icon,
    required this.label,
    this.color = Colors.white,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color, size: 22),
      title: Text(label, style: TextStyle(color: color, fontSize: 14.5, fontWeight: FontWeight.w600)),
      trailing: color == Colors.white
          ? const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20)
          : null,
      onTap: onTap ?? () => Navigator.pop(context),
    );
  }
}
