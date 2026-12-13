import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../player/profile/edit_profile_field.dart';

class EditStoreFieldsSection extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController usernameController;
  final TextEditingController bioController;
  final TextEditingController addressController;
  final TextEditingController hoursController;
  final TextEditingController phoneController;
  final TextEditingController websiteController;
  final TextEditingController tablesController;

  /// Localização da loja (para aparecer no mapa e ver jogadores por perto).
  final bool hasLocation;
  final bool isLocating;
  final VoidCallback onUseCurrentLocation;

  const EditStoreFieldsSection({
    super.key,
    required this.nameController,
    required this.usernameController,
    required this.bioController,
    required this.addressController,
    required this.hoursController,
    required this.phoneController,
    required this.websiteController,
    required this.tablesController,
    required this.hasLocation,
    required this.isLocating,
    required this.onUseCurrentLocation,
  });

  @override
  Widget build(BuildContext context) {
    const divider = Divider(color: AppColors.cardBorder, height: 1);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EditProfileField(label: 'Store', controller: nameController),
          divider,
          EditProfileField(label: 'Handle', controller: usernameController, prefixText: '@'),
          divider,
          EditProfileField(label: 'Bio', controller: bioController, maxLines: 3),
          divider,
          EditProfileField(label: 'Address', controller: addressController, maxLines: 2),
          divider,
          EditProfileField(label: 'Hours', controller: hoursController),
          divider,
          EditProfileField(label: 'Phone', controller: phoneController),
          divider,
          EditProfileField(label: 'Website', controller: websiteController),
          divider,
          EditProfileField(label: 'Tables', controller: tablesController),
          divider,
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: hasLocation ? AppColors.cardBorder : AppColors.pokemonGold),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      hasLocation ? Icons.location_on_rounded : Icons.location_off_outlined,
                      color: hasLocation ? AppColors.accentCyan : AppColors.pokemonGold,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hasLocation ? 'Store location set' : 'Store location not set',
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Players see your store on the map and you can see players nearby. '
                  'Use this while you are at the store.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: OutlinedButton.icon(
                    onPressed: isLocating ? null : onUseCurrentLocation,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.accentCyan,
                      side: const BorderSide(color: AppColors.cardBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: isLocating
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.my_location_rounded, size: 18),
                    label: Text(hasLocation ? 'Update to my current location' : 'Use my current location'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
