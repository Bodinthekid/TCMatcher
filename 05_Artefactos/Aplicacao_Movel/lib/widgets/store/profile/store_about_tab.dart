// Separador "About" do perfil da loja (morada, horário, contactos, mesas).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../models/store/store_profile_data.dart';
import '../../../theme/app_colors.dart';

class StoreAboutTab extends StatelessWidget {
  final StoreProfileData storeData;

  const StoreAboutTab({super.key, required this.storeData});

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onCopy,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.accentCyan, size: 19),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 11.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(value,
                      style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            if (onCopy != null)
              IconButton(
                tooltip: 'Copy',
                onPressed: onCopy,
                icon: const Icon(Icons.copy_rounded, color: AppColors.textMuted, size: 18),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    void copy(String what, String value) {
      Clipboard.setData(ClipboardData(text: value));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$what copied')));
    }

    String orDash(String v) => v.trim().isEmpty ? 'Not specified' : v;
    const divider = Divider(color: AppColors.cardBorder, height: 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Store details',
            style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              _infoRow(
                icon: Icons.location_on_outlined,
                label: 'Address',
                value: orDash(storeData.address),
                onCopy: storeData.address.isEmpty ? null : () => copy('Address', storeData.address),
              ),
              divider,
              _infoRow(icon: Icons.access_time_rounded, label: 'Opening hours', value: orDash(storeData.openingHours)),
              divider,
              _infoRow(
                icon: Icons.phone_outlined,
                label: 'Contact',
                value: orDash(storeData.phone),
                onCopy: storeData.phone.isEmpty ? null : () => copy('Phone', storeData.phone),
              ),
              if (storeData.website.isNotEmpty) ...[
                divider,
                _infoRow(
                  icon: Icons.language_rounded,
                  label: 'Website',
                  value: storeData.website,
                  onCopy: () => copy('Website', storeData.website),
                ),
              ],
              divider,
              _infoRow(
                icon: Icons.table_restaurant_outlined,
                label: 'Play space',
                value: storeData.tablesCount > 0
                    ? '${storeData.tablesCount} tables for casual & tournament play'
                    : 'Not specified',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
