import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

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
          'Editar comunidade',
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
                  labelText: 'Nome da comunidade',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: descCtrl,
                enabled: !isSaving,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Descrição',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Comunidade privada',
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
                    label: const Text('Membros (pesquisar / retirar)'),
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
                                      'Apagar comunidade',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                    content: Text(
                                      'Tens a certeza de que queres apagar "$initialName"?',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(confirmCtx, false),
                                        child: const Text('Cancelar'),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.redAccent,
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: () =>
                                            Navigator.pop(confirmCtx, true),
                                        child: const Text('Apagar'),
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
                    label: const Text('Apagar comunidade'),
                  ),
                ],
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: isSaving ? null : () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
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
                : const Text('Guardar'),
          ),
        ],
      ),
    ),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) {
    nameCtrl.dispose();
    descCtrl.dispose();
  });

  return resultAction;
}