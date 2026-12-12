import 'dart:async' show unawaited;
import 'package:flutter/material.dart';
import '../../models/player/player_community_api_mapper.dart';
import '../../models/player/player_community_models.dart';
import '../../models/store/store_community_models.dart';
import '../../services/shared/app_polling_manager.dart';
import '../../services/shared/auth_services.dart';
import '../../utils/community/community_unread_stack_tracker.dart';
import '../../utils/community/dm_stack_tracker.dart';
import '../../utils/community/player_dm_sync_helper.dart';
import '../../utils/community_time_formatter.dart';
import '../../widgets/player/profile/profile_header_card.dart';
import '../shared/community_controller.dart';

/// Controller da área de comunidades do jogador.
///
/// Faz a ponte entre o [CommunityController] (dados crus da API) e a UI:
/// converte os dados para os modelos do jogador, gere comunidades, canais,
/// mensagens diretas (DMs), contagem de não lidas e polling periódico.
class PlayerCommunityController extends ChangeNotifier {
  // Chaves usadas para registar/remover os callbacks de polling.
  static const String _communitiesPollKey = 'player_community_5s';
  static const String _chatPollKey = 'player_chat_2s';

  // Controller partilhado que fala com a API.
  final CommunityController _api = CommunityController();

  // Controller do campo de texto das mensagens (canal ou DM).
  final TextEditingController messageController = TextEditingController();

  // Mantém a ordem (mais recente primeiro) das conversas de DM.
  final DmStackTracker _dmStack = DmStackTracker();

  // Mantém o estado de não lidas e a ordem da stack de comunidades.
  final CommunityUnreadStackTracker _unreadTracker =
      CommunityUnreadStackTracker();

  // Comunidades em que o jogador já é membro (já ordenadas).
  List<PlayerStoreCommunity> stores = [];

  // Comunidades que o jogador ainda pode descobrir/juntar-se.
  List<PlayerStoreCommunity> _discoverable = [];

  // Conversas diretas existentes.
  List<DirectMessageThread> dmThreads = [];

  // Contactos disponíveis para iniciar novas DMs.
  List<Map<String, dynamic>> dmContacts = [];

  // Estado da seleção atual na UI.
  String? selectedStoreId;
  String? activeChannelId;
  String? activeDmId;

  // Evita atualizar estado depois de o controller ser destruído.
  bool _isDisposed = false;

  // Garante que a seleção automática da 1.ª comunidade só acontece uma vez.
  bool _didAutoSelectInitialStore = false;

  // Estados vindos do controller da API.
  bool get isLoading => _api.isLoading;
  bool get isSubmitting => _api.isSubmitting;
  String? get errorMessage => _api.errorMessage;

  // Nome do utilizador atual (usado nas mensagens enviadas localmente).
  String get _userName => AuthService.currentUserName ?? 'You';

  // Comunidade atualmente selecionada (ou null).
  PlayerStoreCommunity? get selectedStore =>
      stores.where((s) => s.id == selectedStoreId).firstOrNull;

  // Canal atualmente aberto dentro da comunidade selecionada (ou null).
  CommunityChannel? get activeChannel =>
      selectedStore?.channels.where((c) => c.id == activeChannelId).firstOrNull;

  // Conversa de DM atualmente aberta (ou null).
  DirectMessageThread? get activeDm =>
      dmThreads.where((t) => t.id == activeDmId).firstOrNull;

  // Comunidades descobríveis que o jogador ainda não integra.
  List<PlayerStoreCommunity> get availableStoresToJoin {
    final joinedIds = stores.map((s) => s.id).toSet();
    return _discoverable.where((s) => !joinedIds.contains(s.id)).toList();
  }

  PlayerCommunityController() {
    // Sempre que a API muda, sincroniza os dados para a UI.
    _api.addListener(_forwardNotify);
  }

  // Reencaminha as alterações da API: sincroniza e notifica a UI.
  void _forwardNotify() {
    if (_isDisposed) return;
    _syncFromApi();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Auxiliares de conversão
  // ---------------------------------------------------------------------------

  // Converte qualquer valor para int com segurança (fallback: 0).
  int _toInt(dynamic raw) =>
      raw is int ? raw : (raw is num ? raw.toInt() : int.tryParse('$raw') ?? 0);

  // Converte qualquer valor para DateTime (null se vazio ou inválido).
  DateTime? _toDate(dynamic raw) =>
      raw == null || raw.toString().trim().isEmpty
          ? null
          : DateTime.tryParse(raw.toString().trim());

  // ---------------------------------------------------------------------------
  // Polling
  // ---------------------------------------------------------------------------

  // Inicia o polling periódico das comunidades e das DMs.
  void initPolling() {
    AppPollingManager.instance.setCommunitiesCallback(
      _communitiesPollKey,
      () async {
        if (_isDisposed) return;

        // Recarrega comunidades, threads de DM e contactos em paralelo.
        await Future.wait([
          _api.loadCommunities(),
          _refreshDmThreadsAndContacts(),
        ]);
        if (_isDisposed) return;

        // Se há uma comunidade aberta sem canal/DM ativo, atualiza os canais.
        final communityId = PlayerCommunityApiMapper.parseId(selectedStoreId);
        if (communityId != null &&
            activeChannelId == null &&
            activeDmId == null) {
          await _api.loadChannels(communityId, loadMessages: false);
        }
      },
      autoStart: true,
    );
  }

  // Pede à API as threads de DM e os contactos.
  // Usa `dynamic` porque estes métodos podem não existir em todas as versões
  // do CommunityController; os erros são ignorados de propósito.
  Future<void> _refreshDmThreadsAndContacts() async {
    final dynApi = _api as dynamic;
    debugPrint('REFRESH_DMS_START'); // TEMPORÁRIO
    try {
      debugPrint('loadDmThreads: antes'); // TEMPORÁRIO
      await dynApi.loadDmThreads();
      debugPrint('loadDmThreads: depois'); // TEMPORÁRIO
    } catch (e) {
      // TEMPORÁRIO: remover depois de diagnosticar o erro.
      debugPrint('threads err: $e');
    }
    try {
      debugPrint('loadDmContacts: antes'); // TEMPORÁRIO
      await dynApi.loadDmContacts();
      debugPrint('loadDmContacts: depois'); // TEMPORÁRIO
    } catch (e) {
      // TEMPORÁRIO: remover depois de diagnosticar o erro.
      debugPrint('contacts err: $e');
    }
    debugPrint('REFRESH_DMS_END'); // TEMPORÁRIO
  }

  // Inicia o polling rápido (2s) do chat aberto (canal ou DM).
  void _startActiveChatPolling() {
    AppPollingManager.instance.setChatCallback(
      _chatPollKey,
      () async {
        if (_isDisposed) return;
        final communityId = PlayerCommunityApiMapper.parseId(selectedStoreId);
        final channelId = PlayerCommunityApiMapper.parseId(activeChannelId);
        final dmUserId = PlayerCommunityApiMapper.parseId(activeDmId);

        if (channelId != null && communityId != null) {
          // Chat de canal aberto: recarrega as mensagens do canal.
          await _api.loadChannelMessages(
            communityId: communityId,
            channelId: channelId,
          );
        } else if (dmUserId != null) {
          // Chat de DM aberto: recarrega as mensagens diretas.
          await _api.loadDirectMessages(dmUserId);
        }
      },
      autoStart: true,
    );
  }

  // Para o polling do chat ativo.
  void _stopActiveChatPolling() =>
      AppPollingManager.instance.removeChatCallback(_chatPollKey);

  // ---------------------------------------------------------------------------
  // Sincronização API -> UI
  // ---------------------------------------------------------------------------

  // Converte os dados crus da API para os modelos usados pela UI.
  void _syncFromApi() {
    // Todas as comunidades devolvidas pela API, como Map<String, dynamic>.
    final allMaps = _api.communities
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();

    final currentSelectedId =
        selectedStoreId ?? _api.selectedCommunityId?.toString();
    final currentChannelId = activeChannelId;

    // Canais da comunidade atual.
    final mappedChannels = _api.channels.whereType<Map>().map((raw) {
      final ch = Map<String, dynamic>.from(raw);
      return CommunityChannel(
        id: '${ch['id'] ?? ''}',
        name: '${ch['name'] ?? 'general'}',
        topic: '${ch['topic'] ?? ch['description'] ?? ''}',
        category: '${ch['category'] ?? 'General'}',
        isAnnouncement:
            ch['isAnnouncement'] == true || ch['is_announcement'] == true,
        unreadCount: 0,
      );
    }).toList();

    // Mensagens do canal aberto (vazio se nenhum canal estiver aberto).
    final mappedMessages = currentChannelId == null
        ? const <CommunityMessage>[]
        : _api.channelMessages
            .whereType<Map>()
            .map((raw) => PlayerCommunityApiMapper.toCommunityMessage(
                  Map<String, dynamic>.from(raw),
                  channelId: currentChannelId,
                ))
            .toList();

    // Constrói a lista de comunidades em que o jogador é membro.
    final bumped = <String>[]; // IDs que ganharam novas mensagens não lidas.
    final builtStores = <PlayerStoreCommunity>[];
    for (final m in allMaps.where(PlayerCommunityApiMapper.isMember)) {
      final idStr = '${m['id'] ?? ''}';
      final name = '${m['name'] ?? m['store_name'] ?? 'Community'}';
      final isCurrent = idStr == currentSelectedId;

      builtStores.add(PlayerStoreCommunity(
        id: idStr,
        name: name,
        initials: PlayerCommunityApiMapper.buildInitials(name),
        iconUrl: m['icon_url']?.toString() ?? m['avatar_url']?.toString(),
        accentColor: PlayerCommunityApiMapper.colorFromKey(
          idStr.isEmpty ? name : idStr,
        ),
        onlineCount: _toInt(m['online_count']),
        memberCount: _toInt(m['member_count']),
        // O tracker calcula as não lidas efetivas (descontando o já lido).
        unreadCount: _unreadTracker.resolveUnread(
          id: idStr,
          serverUnread: _toInt(m['unread_count'] ?? m['unreadCount']),
          activityAt: _toDate(m['last_message_at'] ?? m['lastMessageAt']),
          isViewingStoreChannel:
              selectedStoreId == idStr && activeChannelId != null,
          bumped: bumped,
        ),
        isPrivate: m['is_private'] == true ||
            m['is_private'] == 1 ||
            m['isPrivate'] == true,
        hasPendingJoinRequest: m['has_pending_request'] == true ||
            m['hasPendingRequest'] == true ||
            '${m['join_request_status'] ?? ''}'.toUpperCase() == 'PENDING',
        // Canais e mensagens só são carregados para a comunidade atual.
        channels: isCurrent ? mappedChannels : const [],
        members: const [],
        messages: isCurrent ? mappedMessages : const [],
      ));
    }

    // Ordena as comunidades: as com novas não lidas sobem na stack.
    stores = _unreadTracker.orderStores(
      built: builtStores,
      bumped: bumped,
      selectedStoreId: selectedStoreId,
      activeChannelId: activeChannelId,
    );

    // Comunidades onde o jogador ainda não é membro.
    _discoverable = allMaps
        .where((m) => !PlayerCommunityApiMapper.isMember(m))
        .map((m) => PlayerCommunityApiMapper.toPlayerStoreCommunity(m))
        .toList();

    // Seleção automática da 1.ª comunidade (apenas uma vez) ou correção
    // da seleção caso a comunidade selecionada já não exista.
    if (selectedStoreId == null) {
      if (!_didAutoSelectInitialStore && stores.isNotEmpty) {
        selectedStoreId = stores.first.id;
        _didAutoSelectInitialStore = true;
      }
    } else if (!stores.any((s) => s.id == selectedStoreId)) {
      selectedStoreId = stores.isNotEmpty ? stores.first.id : null;
      activeChannelId = null;
    }

    // Sincroniza contactos e conversas de DM (via `dynamic`, erros ignorados).
    final dynApi = _api as dynamic;
    try {
      dmContacts = PlayerDmSyncHelper.parseContacts(dynApi.dmContacts);
    } catch (_) {}

    try {
      dmThreads = PlayerDmSyncHelper.syncThreads(
        rawThreads: dynApi.dmThreads,
        rawActiveMessages: _api.directMessages,
        currentThreads: dmThreads,
        activeDmId: activeDmId,
        dmStack: _dmStack,
        toInt: _toInt,
        toDate: _toDate,
      );
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // Ações da UI
  // ---------------------------------------------------------------------------

  // Carrega os dados iniciais: comunidades, DMs e canais da comunidade atual.
  Future<void> loadInitialData({bool joinedOnly = false}) async {
    await Future.wait([
      _api.loadCommunities(joinedOnly: joinedOnly),
      _refreshDmThreadsAndContacts(),
    ]);
    final communityId = PlayerCommunityApiMapper.parseId(
      selectedStoreId ?? _api.selectedCommunityId,
    );
    if (communityId != null) {
      await _api.loadChannels(communityId, loadMessages: false);
    }
  }

  // Junta o jogador a uma comunidade e seleciona-a.
  Future<void> joinStore(PlayerStoreCommunity store) async {
    final communityId = PlayerCommunityApiMapper.parseId(store.id);
    if (communityId == null) return;

    final ok = await _api.joinCommunity(communityId);
    if (ok && !_isDisposed) {
      selectedStoreId = store.id;
      activeChannelId = null;
      activeDmId = null;
      _didAutoSelectInitialStore = true;
      _unreadTracker.markRead(store.id);
      await _api.loadChannels(communityId, loadMessages: false);
      if (!_isDisposed) notifyListeners();
    }
  }

  // Muda para a vista de mensagens diretas (sem comunidade selecionada).
  void selectDms() {
    debugPrint('SELECT_DMS_TAP'); // TEMPORÁRIO: remover depois de diagnosticar.
    _stopActiveChatPolling();
    selectedStoreId = null;
    activeChannelId = null;
    _didAutoSelectInitialStore = true;
    unawaited(_refreshDmThreadsAndContacts());
    notifyListeners();
  }

  // Seleciona uma comunidade, limpa canais/mensagens e carrega os canais.
  Future<void> selectStore(PlayerStoreCommunity store) async {
    _stopActiveChatPolling();
    selectedStoreId = store.id;
    activeChannelId = null;
    activeDmId = null;
    _didAutoSelectInitialStore = true;

    // Marca a comunidade como lida e limpa os dados da anterior.
    _unreadTracker.markRead(store.id);
    _api.channels = [];
    _api.channelMessages = [];
    _syncFromApi();
    notifyListeners();

    final communityId = PlayerCommunityApiMapper.parseId(store.id);
    if (communityId != null) {
      await _api.loadChannels(communityId, loadMessages: false);
      if (!_isDisposed) notifyListeners();
    }
  }

  // Abre uma conversa de DM e começa o polling das suas mensagens.
  Future<void> openDm(DirectMessageThread thread) async {
    activeChannelId = null;
    activeDmId = thread.id;

    // Se a thread é nova, regista-a no topo da stack de DMs.
    final exists = dmThreads.any((t) => t.id == thread.id);
    if (!exists) _dmStack.bump(thread.id, activityAt: DateTime.now());

    // Se já existe, zera as não lidas; se não, adiciona-a à lista.
    final list = exists
        ? dmThreads
            .map((t) => t.id == thread.id
                ? PlayerDmSyncHelper.copyThread(t, unreadCount: 0)
                : t)
            .toList()
        : [...dmThreads, thread];
    dmThreads = _dmStack.orderLifo(list);
    notifyListeners();

    _startActiveChatPolling();
    final otherUserId = PlayerCommunityApiMapper.parseId(thread.id);
    if (otherUserId != null) await _api.loadDirectMessages(otherUserId);
  }

  // Fecha a DM aberta e para o polling.
  void closeDm() {
    _stopActiveChatPolling();
    activeDmId = null;
    notifyListeners();
  }

  // Abre um canal da comunidade atual e começa o polling das mensagens.
  Future<void> selectChannel(CommunityChannel channel) async {
    activeDmId = null;
    activeChannelId = channel.id;

    // Abrir um canal conta como ler a comunidade.
    if (selectedStoreId != null) _unreadTracker.markRead(selectedStoreId!);
    _api.channelMessages = [];
    _syncFromApi();
    notifyListeners();

    _startActiveChatPolling();
    final communityId = PlayerCommunityApiMapper.parseId(selectedStoreId);
    final channelId = PlayerCommunityApiMapper.parseId(channel.id);
    if (communityId != null && channelId != null) {
      await _api.loadChannelMessages(
        communityId: communityId,
        channelId: channelId,
      );
    }
  }

  // Fecha o canal aberto e para o polling.
  void closeChannel() {
    _stopActiveChatPolling();
    activeChannelId = null;
    notifyListeners();
  }

  // Envia a mensagem escrita para o canal aberto.
  Future<void> sendChannelMessage() async {
    final text = messageController.text.trim();
    final communityId = PlayerCommunityApiMapper.parseId(selectedStoreId);
    final channelId = PlayerCommunityApiMapper.parseId(activeChannelId);
    if (text.isEmpty || communityId == null || channelId == null) return;

    final ok = await _api.sendChannelMessage(
      communityId: communityId,
      channelId: channelId,
      content: text,
    );
    if (ok && !_isDisposed) messageController.clear();
  }

  // Envia a mensagem escrita para a DM aberta.
  Future<void> sendDmMessage() async {
    final text = messageController.text.trim();
    final otherUserId = PlayerCommunityApiMapper.parseId(activeDmId);
    if (text.isEmpty || otherUserId == null) return;

    final ok = await _api.sendDirectMessage(
      otherUserId: otherUserId,
      content: text,
    );
    if (!ok || _isDisposed) return;

    messageController.clear();
    _dmStack.bump(activeDmId!, activityAt: DateTime.now());

    // Se a mensagem ainda não apareceu vinda da API, mostra-a localmente
    // para o utilizador ter feedback imediato.
    final current = activeDm;
    if (current != null &&
        !current.messages.any((m) => m.text == text && m.isMe)) {
      final item = DirectMessageItem(
        id: '${DateTime.now().millisecondsSinceEpoch}',
        senderName: _userName,
        senderAvatar: ProfileHeaderCard.savedAvatar,
        timestamp: formatCommunityNow(),
        dateGroup: 'Today',
        text: text,
        isMe: true,
      );
      dmThreads = _dmStack.orderLifo(
        dmThreads
            .map((t) => t.id == activeDmId
                ? PlayerDmSyncHelper.copyThread(
                    t,
                    lastTime: item.timestamp,
                    unreadCount: 0,
                    messages: [...t.messages, item],
                  )
                : t)
            .toList(),
      );
      notifyListeners();
    }
  }

  // Liberta recursos: polling, listeners e controllers.
  @override
  void dispose() {
    _isDisposed = true;
    _stopActiveChatPolling();
    AppPollingManager.instance.removeCommunitiesCallback(_communitiesPollKey);
    _api.removeListener(_forwardNotify);
    _api.dispose();
    messageController.dispose();
    super.dispose();
  }
}