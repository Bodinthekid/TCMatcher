import 'dart:io';
import 'package:flutter/material.dart';
import '../../../models/shared/favorite_game_option.dart';
import '../../../services/shared/avatar_services.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/avatar_picker_helper.dart';

/// Valores escolhidos pela loja no formulário da comunidade.
class StoreCommunityFormValues {
  final String name;
  final String description;
  final int? gameId;
  final File? iconFile;

  const StoreCommunityFormValues({
    required this.name,
    required this.description,
    required this.gameId,
    required this.iconFile,
  });
}

/// Formulário usado para CRIAR a comunidade da loja (primeira vez)
/// e para a EDITAR depois (definições).
class StoreCommunityForm extends StatefulWidget {
  final String title;
  final String subtitle;
  final String submitLabel;
  final String initialName;
  final String initialDescription;
  final int? initialGameId;
  final String? currentIconUrl;

  /// Devolve null se correu bem, senão a mensagem de erro a mostrar.
  final Future<String?> Function(StoreCommunityFormValues values) onSubmit;

  /// Se definido, mostra "Delete community" no fim do formulário.
  final VoidCallback? onDelete;

  const StoreCommunityForm({
    super.key,
    required this.title,
    required this.subtitle,
    required this.submitLabel,
    required this.onSubmit,
    this.initialName = '',
    this.initialDescription = '',
    this.initialGameId,
    this.currentIconUrl,
    this.onDelete,
  });

  @override
  State<StoreCommunityForm> createState() => _StoreCommunityFormState();
}

class _StoreCommunityFormState extends State<StoreCommunityForm> {
  late final _nameCtrl = TextEditingController(text: widget.initialName);
  late final _descCtrl = TextEditingController(text: widget.initialDescription);
  late int? _gameId = widget.initialGameId;
  File? _iconFile;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickIcon() async {
    final file = await AvatarPickerHelper.pickAndCropAvatar();
    if (file != null && mounted) setState(() => _iconFile = file);
  }

  Future<void> _submit() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'The community name must have at least 2 characters.');
      return;
    }
    if (name.length > 120) {
      setState(() => _error = 'The community name can have at most 120 characters.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final err = await widget.onSubmit(StoreCommunityFormValues(
      name: name,
      description: _descCtrl.text.trim(),
      gameId: _gameId,
      iconFile: _iconFile,
    ));
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = err;
    });
  }

  InputDecoration _deco(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textMuted),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.accentCyan),
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      );

  Widget _buildIcon() {
    final remote = AvatarService.resolveAvatarUrl(widget.currentIconUrl);
    final ImageProvider? image = _iconFile != null
        ? FileImage(_iconFile!)
        : (remote != null ? NetworkImage(remote) : null);

    return Center(
      child: GestureDetector(
        onTap: _saving ? null : _pickIcon,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppColors.cardBorder),
                image: image == null
                    ? null
                    : DecorationImage(image: image, fit: BoxFit.cover),
              ),
              child: image == null
                  ? const Icon(Icons.storefront_rounded, color: AppColors.textMuted, size: 38)
                  : null,
            ),
            Positioned(
              right: -4,
              bottom: -4,
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.primaryPurple,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.background, width: 3),
                ),
                child: const Icon(Icons.photo_camera_outlined, color: Colors.white, size: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gameChip({required String label, required int? id, IconData? icon, Color? color}) {
    final selected = _gameId == id;
    return ChoiceChip(
      selected: selected,
      onSelected: _saving ? null : (_) => setState(() => _gameId = id),
      avatar: icon == null
          ? null
          : Icon(icon, size: 16, color: selected ? Colors.white : (color ?? AppColors.textSecondary)),
      label: Text(label),
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.textSecondary,
        fontWeight: FontWeight.w600,
      ),
      showCheckmark: false,
      selectedColor: AppColors.primaryPurple,
      backgroundColor: AppColors.surface,
      side: BorderSide(color: selected ? AppColors.primaryPurple : AppColors.cardBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        Text(
          widget.title,
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          widget.subtitle,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5, height: 1.4),
        ),
        const SizedBox(height: 24),
        _buildIcon(),
        const SizedBox(height: 8),
        const Center(
          child: Text('Tap to choose an image',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ),
        const SizedBox(height: 24),
        _label('COMMUNITY NAME'),
        TextField(
          controller: _nameCtrl,
          enabled: !_saving,
          maxLength: 120,
          style: const TextStyle(color: Colors.white),
          decoration: _deco('e.g. Mana Vault Players'),
        ),
        const SizedBox(height: 8),
        _label('DESCRIPTION'),
        TextField(
          controller: _descCtrl,
          enabled: !_saving,
          minLines: 3,
          maxLines: 5,
          style: const TextStyle(color: Colors.white),
          decoration: _deco('What is this community about? Rules, schedule, vibe…'),
        ),
        const SizedBox(height: 20),
        _label('MAIN GAME'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _gameChip(label: 'All games', id: null, icon: Icons.style_outlined),
            for (final g in kFavoriteGameOptions)
              _gameChip(label: g.label, id: g.apiId, icon: g.icon, color: g.color),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 18),
          Text(_error!, style: const TextStyle(color: AppColors.errorRed, fontSize: 13)),
        ],
        const SizedBox(height: 28),
        SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: _saving ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryPurple,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.primaryPurple.withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: _saving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4),
                  )
                : Text(widget.submitLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          ),
        ),
        if (widget.onDelete != null) ...[
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _saving ? null : widget.onDelete,
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.errorRed, size: 20),
            label: const Text('Delete community',
                style: TextStyle(color: AppColors.errorRed, fontWeight: FontWeight.w700)),
          ),
        ],
      ],
    );
  }
}
