import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../models/store/store_community_models.dart';
import '../../services/shared/auth_services.dart';
import '../../services/shared/avatar_services.dart';
import '../../services/shared/community_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/community/community_presence_resolver.dart';

/// Comunidade da loja, ligada ao servidor.
///
/// A loja usa a comunidade de que é dona (owner_id = utilizador da sessão).
/// Se ainda não tiver nenhuma, `needsSetup` fica true e o ecrã mostra o
/// formulário para a loja a criar como quiser (o servidor cria logo #general).
class StoreCommunityController extends ChangeNotifier {
  static const Duration _messagesPollInterval = Duration(seconds: 4);
  static const int _membersPollEvery = 6; // ~24s

  final TextEditingController messageController = TextEditingController();
  final List<CommunityChannel> channels = [];
  final List<CommunityMessage> messages = [];
  List<CommunityMember> members = [];

  int? communityId;
  String _communityName = '';
  String communityDescription = '';
  int? communityGameId;
  String? communityIconUrl;
  int _onlineCount = 0;
  int _memberCount = 0;

  String selectedChannelId = '';
  bool showingChannelsList = false;
  bool isLoading = true;
  bool isSending = false;

  /// A loja ainda não criou a sua comunidade.
  bool needsSetup = false;
  String? error;

  Timer? _pollTimer;
  int _pollTick = 0;
  bool _polling = false;
  bool _disposed = false;

  StoreCommunityController() {
    load();
  }

  // ---------------------------------------------------------------------------
  // Getters usados pelo ecrã
  // ---------------------------------------------------------------------------

  String get storeName {
    if (_communityName.trim().isNotEmpty) return _communityName;
    final name = AuthService.currentUserName;
    return (name != null && name.trim().isNotEmpty) ? name : 'My Store';
  }

  bool get hasCommunity => communityId != null;
  int get onlineCount => _onlineCount;
  int get totalMembers => _memberCount > 0 ? _memberCount : members.length;

  CommunityChannel get activeChannel => channels.firstWhere(
        (c) => c.id == selectedChannelId,
        orElse: () => channels.isNotEmpty
            ? channels.first
            : const CommunityChannel(id: '', name: 'general', topic: '', category: 'General'),
      );

  List<CommunityMessage> get activeChannelMessages =>
      messages.where((m) => m.channelId == selectedChannelId).toList();

  // ---------------------------------------------------------------------------
  // Carregamento
  // ---------------------------------------------------------------------------

  Future<void> load() async {
    isLoading = true;
    error = null;
    _notify();
    try {
      final community = await _findMyCommunity();
      if (community == null) {
        needsSetup = true;
        communityId = null;
        _pollTimer?.cancel();
        return;
      }
      needsSetup = false;
      _applyCommunity(community);
      await _loadEverything();
    } catch (e) {
      error = _clean(e);
    } finally {
      isLoading = false;
      _notify();
    }
  }

  Future<void> _loadEverything() async {
    await Future.wait([_loadChannels(), _loadMembers()]);
    if (channels.isNotEmpty && !channels.any((c) => c.id == selectedChannelId)) {
      selectedChannelId = channels.first.id;
    }
    await _loadMessages();
    _startPolling();
  }

  /// Comunidade de que a loja é dona, ou null se ainda não criou nenhuma.
  Future<Map<String, dynamic>?> _findMyCommunity() async {
    final myId = AuthService.currentUserId;
    if (myId == null) throw Exception('Session expired. Please sign in again.');
    final raw = await CommunityService.fetchCommunities(joinedOnly: true);
    for (final item in raw.whereType<Map>()) {
      final map = Map<String, dynamic>.from(item);
      if (_parseInt(map['owner_id']) == myId) return map;
    }
    return null;
  }

  /// Nome sugerido no formulário de criação.
  String get suggestedName {
    final name = AuthService.currentUserName?.trim() ?? '';
    return name.length >= 2 ? name : '';
  }

  /// Cria a comunidade da loja. Devolve null se correu bem, senão o erro.
  Future<String?> createCommunity({
    required String name,
    required String description,
    int? gameId,
    File? iconFile,
  }) async {
    try {
      final community = await CommunityService.createCommunity(
        name: name,
        description: description.isEmpty ? null : description,
        gameId: gameId,
      );
      _applyCommunity(community);
      if (iconFile != null) {
        try {
          communityIconUrl = await CommunityService.uploadCommunityIcon(
            communityId: communityId!,
            file: iconFile,
          );
        } catch (_) {
          // A comunidade ficou criada; a imagem pode ser trocada nas definições.
        }
      }
      needsSetup = false;
      showingChannelsList = true;
      isLoading = true;
      _notify();
      await _loadEverything();
      return null;
    } catch (e) {
      return _clean(e);
    } finally {
      isLoading = false;
      _notify();
    }
  }

  /// Edita a comunidade da loja. Devolve null se correu bem, senão o erro.
  Future<String?> updateCommunity({
    required String name,
    required String description,
    int? gameId,
    File? iconFile,
  }) async {
    final id = communityId;
    if (id == null) return 'The community is not loaded yet.';
    try {
      final updated = await CommunityService.updateCommunity(
        communityId: id,
        name: name,
        description: description.isEmpty ? null : description,
        gameId: gameId,
      );
      _applyCommunity(updated);
      if (iconFile != null) {
        communityIconUrl = await CommunityService.uploadCommunityIcon(
          communityId: id,
          file: iconFile,
        );
      }
      _notify();
      return null;
    } catch (e) {
      return _clean(e);
    }
  }

  /// Apaga a comunidade da loja (canais e mensagens incluídos) e volta ao
  /// ecrã de criação. Devolve null se correu bem, senão o erro.
  Future<String?> deleteCommunity() async {
    final id = communityId;
    if (id == null) return 'The community is not loaded yet.';
    try {
      await CommunityService.deleteCommunity(id);
      _pollTimer?.cancel();
      communityId = null;
      _communityName = '';
      communityDescription = '';
      communityGameId = null;
      communityIconUrl = null;
      _onlineCount = 0;
      _memberCount = 0;
      channels.clear();
      messages.clear();
      members = [];
      selectedChannelId = '';
      showingChannelsList = false;
      needsSetup = true;
      _notify();
      return null;
    } catch (e) {
      return _clean(e);
    }
  }

  void _applyCommunity(Map<String, dynamic> map) {
    communityId = _parseInt(map['id']) ?? communityId;
    if (communityId == null) {
      throw Exception('Could not load the store community.');
    }
    _communityName = (map['name'] ?? _communityName).toString();
    communityDescription = (map['description'] ?? '').toString();
    communityGameId = _parseInt(map['game_id']);
    final icon = map['icon_url']?.toString();
    if (icon != null && icon.isNotEmpty) communityIconUrl = icon;
    _onlineCount = _parseInt(map['online_count']) ?? _onlineCount;
    _memberCount = _parseInt(map['member_count']) ?? _memberCount;
  }

  Future<void> _loadChannels() async {
    final id = communityId;
    if (id == null) return;
    final raw = await CommunityService.fetchChannels(id);
    final parsed = raw.whereType<Map>().map((ch) {
      final m = Map<String, dynamic>.from(ch);
      final name = (m['name'] ?? 'general').toString();
      return CommunityChannel(
        id: (m['id'] ?? '').toString(),
        name: name,
        topic: (m['topic'] ?? m['description'] ?? '').toString(),
        category: (m['category'] ?? 'General').toString(),
        isAnnouncement: name.contains('announce'),
      );
    }).where((c) => c.id.isNotEmpty);
    channels
      ..clear()
      ..addAll(parsed);
  }

  Future<void> _loadMembers() async {
    final id = communityId;
    if (id == null) return;
    final raw = await CommunityService.fetchCommunityMembers(id);
    members = raw.whereType<Map>().map((item) {
      final m = Map<String, dynamic>.from(item);
      final presence = CommunityPresenceResolver.resolveFromMap(m);
      final role = (m['role'] ?? '').toString().toUpperCase();
      final isStore = _parseInt(m['account_type_id']) == 2 || role == 'OWNER';
      return CommunityMember(
        name: (m['name'] ?? m['username'] ?? 'Member').toString(),
        role: isStore ? 'STORE' : (role == 'MOD' || role == 'ADMIN' ? 'MOD' : 'MEMBER'),
        avatarUrl: AvatarService.resolveAvatarUrl(m['avatar_url']?.toString()) ?? '',
        statusColor: presence.color,
        isOnline: presence.color != AppColors.statusOffline,
      );
    }).toList();
    _memberCount = members.length;
  }

  Future<void> _loadMessages() async {
    final id = communityId;
    final channelId = int.tryParse(selectedChannelId);
    if (id == null || channelId == null) return;
    final raw = await CommunityService.fetchChannelMessages(
      communityId: id,
      channelId: channelId,
    );
    // O canal pode ter mudado enquanto esperávamos pela resposta.
    if (selectedChannelId != channelId.toString()) return;
    final parsed = raw
        .whereType<Map>()
        .map((m) => _toMessage(Map<String, dynamic>.from(m), selectedChannelId))
        .toList();
    messages
      ..removeWhere((m) => m.channelId == selectedChannelId)
      ..addAll(parsed);
  }

  // ---------------------------------------------------------------------------
  // Ações
  // ---------------------------------------------------------------------------

  Future<void> refresh() => load();

  void selectChannel(CommunityChannel channel) {
    selectedChannelId = channel.id;
    showingChannelsList = false;
    _notify();
    _loadMessages().then((_) => _notify()).catchError((Object e) {
      error = _clean(e);
      _notify();
    });
  }

  void showChannelsList() {
    showingChannelsList = true;
    _notify();
  }

  /// Cria um canal no servidor. Devolve null se correu bem, senão o erro.
  Future<String?> createChannel(String name, {String category = 'Text Channels'}) async {
    final id = communityId;
    if (id == null) return 'The community is not loaded yet.';
    try {
      final created = await CommunityService.createChannel(
        communityId: id,
        name: name,
        category: category,
      );
      await _loadChannels();
      final newId = (created['id'] ?? '').toString();
      if (newId.isNotEmpty) selectedChannelId = newId;
      showingChannelsList = false;
      messages.removeWhere((m) => m.channelId == selectedChannelId);
      _notify();
      await _loadMessages();
      _notify();
      return null;
    } catch (e) {
      return _clean(e);
    }
  }

  /// Apaga um canal no servidor. Devolve null se correu bem, senão o erro.
  Future<String?> deleteChannel(CommunityChannel channel) async {
    final id = communityId;
    final channelId = int.tryParse(channel.id);
    if (id == null || channelId == null) return 'Invalid channel.';
    if (channels.length <= 1) return 'The community needs at least one channel.';
    try {
      await CommunityService.deleteChannel(communityId: id, channelId: channelId);
      await _loadChannels();
      if (!channels.any((c) => c.id == selectedChannelId) && channels.isNotEmpty) {
        selectedChannelId = channels.first.id;
      }
      messages.removeWhere((m) => m.channelId == channel.id);
      _notify();
      await _loadMessages();
      _notify();
      return null;
    } catch (e) {
      return _clean(e);
    }
  }

  /// Envia a mensagem escrita. Devolve null se correu bem, senão o erro.
  Future<String?> sendMessage() async {
    final text = messageController.text.trim();
    final id = communityId;
    final channelId = int.tryParse(selectedChannelId);
    if (text.isEmpty || isSending) return null;
    if (id == null || channelId == null) return 'Choose a channel first.';

    isSending = true;
    messageController.clear();
    _notify();
    try {
      final sent = await CommunityService.sendChannelMessage(
        communityId: id,
        channelId: channelId,
        content: text,
      );
      final msg = _toMessage(sent, channelId.toString());
      if (msg.id.isNotEmpty && !messages.any((m) => m.id == msg.id)) {
        messages.add(msg);
      }
      return null;
    } catch (e) {
      // Devolve o texto à caixa para não se perder.
      if (messageController.text.isEmpty) messageController.text = text;
      return _clean(e);
    } finally {
      isSending = false;
      _notify();
    }
  }

  // ---------------------------------------------------------------------------
  // Atualização automática
  // ---------------------------------------------------------------------------

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_messagesPollInterval, (_) => _poll());
  }

  Future<void> _poll() async {
    if (_polling || _disposed || communityId == null) return;
    _polling = true;
    try {
      _pollTick++;
      await _loadMessages();
      if (_pollTick % _membersPollEvery == 0) {
        await Future.wait([_loadChannels(), _loadMembers()]);
      }
      _notify();
    } catch (_) {
      // Falhas pontuais de rede não interrompem o ecrã.
    } finally {
      _polling = false;
    }
  }

  // ---------------------------------------------------------------------------
  // Auxiliares
  // ---------------------------------------------------------------------------

  CommunityMessage _toMessage(Map<String, dynamic> m, String channelId) {
    final sentAt = DateTime.tryParse((m['sent_at'] ?? '').toString())?.toLocal();
    final isStore = _parseInt(m['sender_account_type_id']) == 2;
    return CommunityMessage(
      id: (m['id'] ?? '').toString(),
      channelId: channelId,
      author: (m['sender_name'] ?? m['sender_username'] ?? 'Member').toString(),
      role: isStore ? 'STORE' : 'PLAYER',
      timestamp: sentAt == null ? '' : _formatTime(sentAt),
      dateGroup: sentAt == null ? 'Today' : _dateGroup(sentAt),
      avatarUrl: AvatarService.resolveAvatarUrl(m['sender_avatar_url']?.toString()) ?? '',
      text: (m['content'] ?? '').toString(),
    );
  }

  static String _formatTime(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static String _dateGroup(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  static int? _parseInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw == null) return null;
    return int.tryParse(raw.toString());
  }

  static String _clean(Object e) => e.toString().replaceFirst('Exception: ', '');

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _pollTimer?.cancel();
    messageController.dispose();
    super.dispose();
  }
}
