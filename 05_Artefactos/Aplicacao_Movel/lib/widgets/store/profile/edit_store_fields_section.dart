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
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
