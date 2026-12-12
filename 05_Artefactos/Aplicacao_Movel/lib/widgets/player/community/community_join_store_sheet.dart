import 'package:flutter/material.dart';
import '../../../models/player/player_community_models.dart';
import '../../../theme/app_colors.dart';

/// Exibe o bottom sheet para procurar e entrar (ou solicitar entrada) em comunidades.
void showJoinStoreCommunitySheet({
  required BuildContext context,
  required List<PlayerStoreCommunity> availableStores,
  required ValueChanged<PlayerStoreCommunity> onJoinStore,
  ValueChanged<PlayerStoreCommunity>? onRequestJoinPrivateStore,
}) {
  showModalBottomSheet<void>(
    context: context,
    // Permite controlar a altura do modal e lidar melhor com o teclado aberto.
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      final searchController = TextEditingController();
      String query = '';

      return StatefulBuilder(
        builder: (ctx, setModalState) {
          // Normaliza o texto da lupa para filtrar comunidades pelo nome sem diferenciar maiúsculas.
          final normalizedQuery = query.trim().toLowerCase();
          final filteredStores = availableStores.where((store) {
            if (normalizedQuery.isEmpty) return true;
            return store.name.toLowerCase().contains(normalizedQuery);
          }).toList();

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                // Compensa a altura do teclado quando o campo de pesquisa está focado.
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: SizedBox(
                // Limita a altura do conteúdo para que o ListView role sem causar overflow.
                height: MediaQuery.of(ctx).size.height * 0.68,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Join Store Communities',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Campo de busca com lupa para filtrar comunidades pelo nome.
                    TextField(
                      controller: searchController,
                      onChanged: (value) => setModalState(() => query = value),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Search community by name...',
                        hintStyle:
                            const TextStyle(color: AppColors.textSecondary),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: AppColors.textSecondary,
                        ),
                        // Botão para limpar rapidamente o filtro de busca.
                        suffixIcon: query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.close,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: () {
                                  searchController.clear();
                                  setModalState(() => query = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: AppColors.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Lista rolável com ListView.builder para evitar bottom overflow.
                    Expanded(
                      child: filteredStores.isEmpty
                          ? const Center(
                              child: Text(
                                'No communities found.',
                                style: TextStyle(color: AppColors.textSecondary),
                              ),
                            )
                          : ListView.builder(
                              itemCount: filteredStores.length,
                              itemBuilder: (context, index) {
                                final store = filteredStores[index];

                                // Lê diretamente do modelo atualizado no Step 2.
                                final isPrivate = store.isPrivate;
                                final isPending = store.hasPendingJoinRequest;

                                // Define o texto do botão conforme o estado da comunidade.
                                final actionLabel = isPending
                                    ? 'Pending'
                                    : (isPrivate ? 'Request' : 'Join');

                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: CircleAvatar(
                                    backgroundColor: store.accentColor
                                        .withValues(alpha: 0.2),
                                    child: Text(
                                      store.initials,
                                      style: TextStyle(
                                        color: store.accentColor,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          store.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      // Ícone de cadeado indica comunidade privada.
                                      if (isPrivate)
                                        const Padding(
                                          padding: EdgeInsets.only(left: 6),
                                          child: Icon(
                                            Icons.lock_outline,
                                            size: 16,
                                            color: Colors.amber,
                                          ),
                                        ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    isPrivate
                                        ? (isPending
                                            ? 'Private • Awaiting creator approval'
                                            : 'Private • Requires creator approval')
                                        : '${store.memberCount} members',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  trailing: ElevatedButton(
                                    // Desabilita o botão se já existe pedido pendente.
                                    onPressed: isPending
                                        ? null
                                        : () {
                                            if (isPrivate &&
                                                onRequestJoinPrivateStore !=
                                                    null) {
                                              onRequestJoinPrivateStore(store);
                                            } else {
                                              onJoinStore(store);
                                            }
                                            Navigator.pop(ctx);
                                          },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primaryPurple,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                    ),
                                    child: Text(actionLabel),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}