import 'package:flutter/material.dart';
import '../../../models/player/match_preferences_model.dart';
import '../../../models/player/matchmaking_models.dart';
import '../../../theme/app_colors.dart';
import '../../shared/fit_label.dart';

/// Escolha do formato e do estilo antes de mostrar o QR.
Future<({int formatId, String playStyle})?> showQrFormatSheet({
  required BuildContext context,
  required List<GameFormat> formats,
  required int? initialFormatId,
  required PlayStyleOption initialStyle,
}) {
  return showModalBottomSheet<({int formatId, String playStyle})>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _QrFormatSheet(
      formats: formats,
      initialFormatId: initialFormatId,
      initialStyle: initialStyle,
    ),
  );
}

class _QrFormatSheet extends StatefulWidget {
  final List<GameFormat> formats;
  final int? initialFormatId;
  final PlayStyleOption initialStyle;

  const _QrFormatSheet({
    required this.formats,
    required this.initialFormatId,
    required this.initialStyle,
  });

  @override
  State<_QrFormatSheet> createState() => _QrFormatSheetState();
}

class _QrFormatSheetState extends State<_QrFormatSheet> {
  GameFormat? _format;
  late bool _competitive = widget.initialStyle == PlayStyleOption.competitive;

  @override
  void initState() {
    super.initState();
    _format = widget.formats.where((f) => f.id == widget.initialFormatId).firstOrNull ??
        widget.formats.firstOrNull;
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8, bottom: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
          selectedColor: AppColors.primaryPurple,
          backgroundColor: AppColors.background,
          side: BorderSide(color: selected ? AppColors.primaryPurple : AppColors.cardBorder),
          labelStyle: TextStyle(
            color: selected ? Colors.white : AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
          showCheckmark: false,
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Show match QR',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
            ),
            _label('FORMAT'),
            if (widget.formats.isEmpty)
              const Text(
                'Could not load the formats. Pull to refresh and try again.',
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              Wrap(
                children: widget.formats
                    .map((f) => _chip(
                          f.isMultiplayer ? '${f.name} (${f.playersLabel})' : f.name,
                          _format?.id == f.id,
                          () => setState(() => _format = f),
                        ))
                    .toList(),
              ),
            _label('PLAY STYLE'),
            Wrap(
              children: [
                _chip('Casual', !_competitive, () => setState(() => _competitive = false)),
                _chip('Competitive', _competitive, () => setState(() => _competitive = true)),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _format == null
                    ? null
                    : () => Navigator.of(context).pop((
                          formatId: _format!.id,
                          playStyle: _competitive ? 'competitive' : 'casual',
                        )),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPurple,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.primaryPurpleDark,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const FitLabel('Show QR', icon: Icons.qr_code_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
