import 'package:flutter/material.dart';
import '../../data/store/store_community_messages_mock.dart';
import '../../data/store/store_community_mock_data.dart';
import '../../models/store/store_community_models.dart';
import '../../services/shared/auth_services.dart';
import '../../utils/community_time_formatter.dart';

class StoreCommunityController extends ChangeNotifier {
  final TextEditingController messageController = TextEditingController();
  final List<CommunityChannel> channels = List.of(StoreCommunityMockData.channels);
  final List<CommunityMessage> messages = List.of(StoreCommunityMessagesMock.initialMessages);

  late String selectedChannelId = channels[1].id;
  bool showingChannelsList = false;

  String get storeName {
    final name = AuthService.currentUserName;
    return (name != null && name.trim().isNotEmpty) ? name : 'Mana Vault Games';
  }

  int get onlineCount => StoreCommunityMockData.members.where((m) => m.isOnline).length;
  int get totalMembers => StoreCommunityMockData.members.length;
  List<CommunityMember> get members => StoreCommunityMockData.members;

  CommunityChannel get activeChannel => channels.firstWhere(
        (c) => c.id == selectedChannelId,
        orElse: () => channels.first,
      );

  List<CommunityMessage> get activeChannelMessages =>
      messages.where((m) => m.channelId == selectedChannelId).toList();

  void selectChannel(CommunityChannel channel) {
    selectedChannelId = channel.id;
    showingChannelsList = false;
    notifyListeners();
  }

  void showChannelsList() {
    showingChannelsList = true;
    notifyListeners();
  }

  void addChannel(CommunityChannel channel) {
    channels.add(channel);
    selectedChannelId = channel.id;
    showingChannelsList = false;
    notifyListeners();
  }

  void sendMessage() {
    final text = messageController.text.trim();
    if (text.isEmpty) return;

    messages.add(CommunityMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      channelId: selectedChannelId,
      author: storeName,
      role: 'STORE',
      timestamp: formatCommunityNow(),
      dateGroup: 'Today',
      avatarUrl: 'https://i.pravatar.cc/150?img=68',
      text: text,
    ));
    messageController.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }
}
