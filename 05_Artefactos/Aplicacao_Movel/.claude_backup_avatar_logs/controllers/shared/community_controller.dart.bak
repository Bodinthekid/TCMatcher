import 'package:flutter/material.dart';
import '../../services/shared/community_service.dart';

class CommunityController extends ChangeNotifier {
  bool isLoading = false;
  bool isSubmitting = false;
  String? errorMessage;

  List<dynamic> communities = [];
  List<dynamic> channels = [];
  List<dynamic> channelMessages = [];
  List<dynamic> directMessages = [];
  List<dynamic> dmThreads = [];
  List<dynamic> dmContacts = [];
  List<dynamic> communityMembers = [];

  int? selectedCommunityId;
  int? selectedChannelId;

  int? _parseId(dynamic rawId) {
    if (rawId is int) return rawId;
    if (rawId == null) return null;
    return int.tryParse(rawId.toString());
  }

  void clearError() {
    if (errorMessage != null) {
      errorMessage = null;
      notifyListeners();
    }
  }

  // --- COMUNIDADES ---

  Future<void> loadCommunities({bool joinedOnly = false}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      communities = await CommunityService.fetchCommunities(
        joinedOnly: joinedOnly,
      );

      final hasSelected = communities.any(
        (item) => _parseId(item['id']) == selectedCommunityId,
      );

      if (!hasSelected) {
        selectedCommunityId = communities.isNotEmpty
            ? _parseId(communities.first['id'])
            : null;
      }
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createCommunity({
    required String name,
    String? description,
    int? gameId,
    bool isPrivate = false,
  }) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      final created = await CommunityService.createCommunity(
        name: name,
        description: description,
        gameId: gameId,
        isPrivate: isPrivate,
      );

      selectedCommunityId = _parseId(created['id']);
      await loadCommunities();

      if (selectedCommunityId != null) {
        await loadChannels(selectedCommunityId!);
      }
      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> updateCommunity({
    required int communityId,
    required String name,
    String? description,
    int? gameId,
    bool isPrivate = false,
  }) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await CommunityService.updateCommunity(
        communityId: communityId,
        name: name,
        description: description,
        gameId: gameId,
        isPrivate: isPrivate,
      );
      await loadCommunities();
      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> joinCommunity(int communityId) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await CommunityService.joinCommunity(communityId);
      selectedCommunityId = communityId;
      await loadCommunities();
      await loadChannels(communityId);
      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> leaveCommunity(int communityId) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await CommunityService.leaveCommunity(communityId);
      await loadCommunities();
      if (selectedCommunityId == communityId) {
        channels = [];
        channelMessages = [];
        selectedChannelId = null;
      }
      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> deleteCommunity(int communityId) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await CommunityService.deleteCommunity(communityId);
      if (selectedCommunityId == communityId) {
        selectedCommunityId = null;
        selectedChannelId = null;
        channels = [];
        channelMessages = [];
      }
      await loadCommunities();
      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  // --- MEMBROS ---

  Future<List<dynamic>> fetchCommunityMembers(int communityId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final members = await CommunityService.fetchCommunityMembers(communityId);
      communityMembers = members;
      return members;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      return const [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadCommunityMembers(int communityId) async {
    await fetchCommunityMembers(communityId);
  }

  Future<bool> removeCommunityMember({
    required int communityId,
    required int memberId,
  }) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await CommunityService.removeCommunityMember(
        communityId: communityId,
        memberId: memberId,
      );
      communityMembers = communityMembers
          .where((m) => _parseId(m['user_id'] ?? m['id']) != memberId)
          .toList();
      await loadCommunities();
      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  // --- CANAIS ---

  Future<void> loadChannels(
    int communityId, {
    int? preferredChannelId,
    bool loadMessages = true,
  }) async {
    selectedCommunityId = communityId;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      channels = await CommunityService.fetchChannels(communityId);

      if (channels.isEmpty) {
        selectedChannelId = null;
        channelMessages = [];
        return;
      }

      final candidateId = preferredChannelId ?? selectedChannelId;
      final exists = channels.any((ch) => _parseId(ch['id']) == candidateId);

      selectedChannelId =
          exists ? candidateId : _parseId(channels.first['id']);

      if (selectedChannelId != null && loadMessages) {
        await loadChannelMessages(
          communityId: communityId,
          channelId: selectedChannelId!,
        );
      }
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createChannel({
    required int communityId,
    required String name,
    String category = 'General',
  }) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      final created = await CommunityService.createChannel(
        communityId: communityId,
        name: name,
        category: category,
      );

      channels = [...channels, created];
      final newChannelId = _parseId(created['id']);
      if (newChannelId != null) {
        selectedChannelId = newChannelId;
        await loadChannelMessages(
          communityId: communityId,
          channelId: newChannelId,
        );
      }
      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> deleteChannel({
    required int communityId,
    required int channelId,
  }) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await CommunityService.deleteChannel(
        communityId: communityId,
        channelId: channelId,
      );
      channels = channels
          .where((ch) => _parseId(ch['id']) != channelId)
          .toList();

      if (selectedChannelId == channelId) {
        selectedChannelId = channels.isNotEmpty
            ? _parseId(channels.first['id'])
            : null;
        if (selectedChannelId != null) {
          await loadChannelMessages(
            communityId: communityId,
            channelId: selectedChannelId!,
          );
        } else {
          channelMessages = [];
        }
      }
      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  // --- MENSAGENS DE CANAL ---

  Future<void> loadChannelMessages({
    required int communityId,
    required int channelId,
  }) async {
    selectedCommunityId = communityId;
    selectedChannelId = channelId;
    errorMessage = null;

    try {
      channelMessages = await CommunityService.fetchChannelMessages(
        communityId: communityId,
        channelId: channelId,
      );
      notifyListeners();
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  Future<bool> sendChannelMessage({
    required int communityId,
    required int channelId,
    required String content,
  }) async {
    if (content.trim().isEmpty) return false;
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      final created = await CommunityService.sendChannelMessage(
        communityId: communityId,
        channelId: channelId,
        content: content,
      );
      channelMessages = [...channelMessages, created];
      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

    // --- MENSAGENS DIRETAS (DMs) ---

    Future<void> loadDmThreads() async {
    try {
      final res = await CommunityService.fetchDirectThreads();
      dmThreads = res;
      debugPrint('DM_THREADS_COUNT: ${dmThreads.length}');
      notifyListeners();
    } catch (e) {
      debugPrint('loadDmThreads error: $e');
    }
  }

  Future<void> loadDmContacts() async {
    try {
      final res = await CommunityService.fetchDmContacts();
      dmContacts = res;
      debugPrint('DM_CONTACTS_COUNT: ${dmContacts.length}');
      notifyListeners();
    } catch (e) {
      debugPrint('loadDmContacts error: $e');
    }
  }

  Future<void> loadDirectMessages(int otherUserId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      directMessages = await CommunityService.fetchDirectMessages(otherUserId);
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> sendDirectMessage({
    required int otherUserId,
    required String content,
  }) async {
    if (content.trim().isEmpty) return false;
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      final created = await CommunityService.sendDirectMessage(
        otherUserId: otherUserId,
        content: content,
      );
      directMessages = [...directMessages, created];
      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }
}