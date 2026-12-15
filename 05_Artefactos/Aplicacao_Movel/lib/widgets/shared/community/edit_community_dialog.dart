// Diálogo para editar ou apagar uma comunidade (usado pelo dono).
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/dialog_helpers.dart';

Future<String?> showEditCommunityModal({
  required BuildContext context,
  required String initialName,
  required String initialDescription,
  required bool initialIsPrivate,
  required bool isOwner,
  required Future<bool> Function(
    String name,
    String description,
    bool isPrivate,
  ) onSave,
  Future<void> Function()? onOpenMembers,
  Future<bool> Function()? onDeleteCommunity,
}) async {
  final nameCtrl = TextEditingController(text: initialName);
  final descCtrl = TextEditingController(text: initialDescription);
  bool isPrivate = initialIsPrivate;
  bool isSaving = false;
  String? resultAction;

  await showDialog<void>(
    context: context,
    barrierDismissible: !isSaving,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Edit community',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: nameCtrl,
                enabled: !isSaving,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Community name',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: descCtrl,
                enabled: !isSaving,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Description',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Private community',
                  style: TextStyle(color: Colors.white),
                ),
                value: isPrivate,
                onChanged: isSaving
                    ? null
                    : (v) => setModalState(() => isPrivate = v),
              ),
              if (isOwner) ...[
                const Divider(color: Colors.white24, height: 24),
                if (onOpenMembers != null)
                  OutlinedButton.icon(
                    onPressed: isSaving
                        ? null
                        : () async {
                            await onOpenMembers();
                          },
                    icon: const Icon(Icons.group_outlined),
                    label: const Text('Members (search / remove)'),
                  ),
                if (onDeleteCommunity != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                    ),
                    onPressed: isSaving
                        ? null
                        : () async {
                            final confirmed = await showDialog<bool>(
                                  context: ctx,
                                  builder: (confirmCtx) => AlertDialog(
                                    backgroundColor: AppColors.surface,
                                    title: const Text(
                                      'Delete community',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                    content: Text(
                                      'Are you sure you want to delete "$initialName"?',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(confirmCtx, false),
                                        child: const Text('Cancel'),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.redAccent,
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: () =>
                                            Navigator.pop(confirmCtx, true),
                                        child: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                                ) ??
                                false;

                            if (!confirmed) return;

                            setModalState(() => isSaving = true);
                            final deleted = await onDeleteCommunity();
                            if (!ctx.mounted) return;
                            setModalState(() => isSaving = false);

                            if (deleted) {
                              resultAction = 'deleted';
                              Navigator.pop(ctx);
                            }
                          },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete community'),
                  ),
                ],
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: isSaving ? null : () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: isSaving
                ? null
                : () async {
                    setModalState(() => isSaving = true);
                    final ok = await onSave(
                      nameCtrl.text,
                      descCtrl.text,
                      isPrivate,
                    );
                    if (!ctx.mounted) return;
                    setModalState(() => isSaving = false);
                    if (ok) {
                      resultAction = 'updated';
                      Navigator.pop(ctx);
                    }
                  },
            child: isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
    ),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) {
    // Só depois de o diálogo acabar de fechar (evita o erro _dependents.isEmpty)
    disposeAfterDialog([nameCtrl, descCtrl]);
  });

  return resultAction;
}