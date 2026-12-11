import 'package:flutter/material.dart';
import '../../../models/player/player_community_models.dart';
import '../../../models/store/store_community_models.dart';
import '../../../screens/store/store_channel_details_screen.dart';
import 'community_channel_chat_view.dart';
import 'community_dm_chat_view.dart';
import 'player_community_hub_view.dart';

/// Alterna entre a conversa direta (DM) ativa, o chat de canal selecionado
/// e o hub principal de comunidades/canais do jogador.
class PlayerCommunityActiveView extends StatelessWidget {
  // Comunidades das quais o jogador participa.
  final List<PlayerStoreCommunity> stores;

  // Conversas diretas (DMs) abertas.
  final List<DirectMessageThread> dmThreads;

  // Comunidade atualmente selecionada no hub/canais.
  final PlayerStoreCommunity? selectedStore;

  // ID da comunidade selecionada.
  final String? selectedStoreId;

  // Canal aberto no momento (quando em modo chat de canal).
  final CommunityChannel? activeChannel;

  // ID do canal ativo.
  final String? activeChannelId;

  // Thread de DM aberta no momento (quando em modo DM).
  final DirectMessageThread? activeDm;

  // Controlador partilhado do campo de mensagem.
  final TextEditingController messageController;

  // Callbacks de navegação e envio de mensagens.
  final VoidCallback onBackFromDm;
  final VoidCallback onSendDm;
  final VoidCallback onBackFromChannel;
  final VoidCallback onSendChannel;
  final VoidCallback onSelectDms;
  final ValueChanged<PlayerStoreCommunity> onSelectStore;
  final VoidCallback onDiscoverStoresTap;
  final ValueChanged<DirectMessageThread> onThreadTap;
  final ValueChanged<CommunityChannel> onChannelSelected;

  // Callback opcional para o criador editar a comunidade (nome, descrição, privacidade e foto).
  final ValueChanged<PlayerStoreCommunity>? onEditCommunityTap;

  const PlayerCommunityActiveView({
    super.key,
    required this.stores,
    required this.dmThreads,
    required this.selectedStore,
    required this.selectedStoreId,
    required this.activeChannel,
    required this.activeChannelId,
    required this.activeDm,
    required this.messageController,
    required this.onBackFromDm,
    required this.onSendDm,
    required this.onBackFromChannel,
    required this.onSendChannel,
    required this.onSelectDms,
    required this.onSelectStore,
    required this.onDiscoverStoresTap,
    required this.onThreadTap,
    required this.onChannelSelected,
    this.onEditCommunityTap,
  });

  @override
  Widget build(BuildContext context) {
    // 1. Prioriza a conversa direta (DM) quando há uma thread ativa.
    if (activeDm != null) {
      return CommunityDmChatView(
        key: ValueKey('dm_${activeDm!.id}'),
        thread: activeDm!,
        messageController: messageController,
        onBack: onBackFromDm,
        onSend: onSendDm,
      );
    }

    // 2. Exibe o chat do canal quando há comunidade e canal selecionados.
    if (selectedStore != null && activeChannel != null) {
      return CommunityChannelChatView(
        key: ValueKey('ch_${activeChannel!.id}'),
        channel: activeChannel!,
        memberCount: selectedStore!.memberCount,
        messages: selectedStore!.messages,
        messageController: messageController,
        onBackToChannels: onBackFromChannel,
        onChannelDetailsTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StoreChannelDetailsScreen(
              channel: activeChannel!,
              members: selectedStore!.members,
              messages: selectedStore!.messages
                  .where((m) => m.channelId == activeChannel!.id)
                  .toList(),
            ),
          ),
        ),
        onSend: onSendChannel,
      );
    }

    // 3. Caso contrário, exibe o hub de comunidades, cabeçalho e lista de canais.
    return PlayerCommunityHubView(
      key: const ValueKey('community_hub'),
      stores: stores,
      dmThreads: dmThreads,
      selectedStore: selectedStore,
      selectedStoreId: selectedStoreId,
      activeChannelId: activeChannelId,
      onSelectDms: onSelectDms,
      onSelectStore: onSelectStore,
      onDiscoverStoresTap: onDiscoverStoresTap,
      onThreadTap: onThreadTap,
      onChannelSelected: onChannelSelected,
      // Repassa apenas se o PlayerCommunityHubView aceitar o parâmetro;
      // se ainda não aceitar, remova esta linha até atualizar o hub.
      // onEditCommunityTap: onEditCommunityTap,
    );
  }
}