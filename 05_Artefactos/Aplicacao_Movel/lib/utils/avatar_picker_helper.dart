// Escolher uma imagem da galeria e recortá-la (avatar quadrado ou banner 16:9).
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_colors.dart';

class AvatarPickerHelper {
  static final ImagePicker _picker = ImagePicker();

  static Future<File?> pickImageFromGallery() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    return picked == null ? null : File(picked.path);
  }

  static Future<File?> pickAndCropAvatar() => _pickAndCrop(
        ratioX: 1,
        ratioY: 1,
        preset: CropAspectRatioPreset.square,
      );

  static Future<File?> pickAndCropBanner() => _pickAndCrop(
        ratioX: 16,
        ratioY: 9,
        preset: CropAspectRatioPreset.ratio16x9,
      );

  static Future<File?> _pickAndCrop({
    required double ratioX,
    required double ratioY,
    required CropAspectRatioPreset preset,
  }) async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );
    if (picked == null) return null;

    final cropped = await ImageCropper().cropImage(
      sourcePath: picked.path,
      aspectRatio: CropAspectRatio(ratioX: ratioX, ratioY: ratioY),
      compressFormat: ImageCompressFormat.jpg,
      compressQuality: 85,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Photo',
          toolbarColor: AppColors.surface,
          toolbarWidgetColor: Colors.white,
          activeControlsWidgetColor: AppColors.accentCyan,
          lockAspectRatio: true,
          initAspectRatio: preset,
        ),
        IOSUiSettings(
          title: 'Crop Photo',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
        ),
      ],
    );
    return cropped == null ? null : File(cropped.path);
  }
}