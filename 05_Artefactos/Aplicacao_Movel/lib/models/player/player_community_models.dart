import 'package:flutter/material.dart';
import '../store/store_community_models.dart';

/// Modelo de comunidade exibido na área de comunidades do jogador.
class PlayerStoreCommunity {
  // Identificador único da comunidade.
  final String id;

  // Nome da comunidade ou loja.
  final String name;

  // Iniciais usadas como fallback visual quando não há imagem.
  final String initials;

  // URL ou caminho local da imagem/ícone da comunidade.
  final String? iconUrl;

  // Cor de destaque associada à comunidade para avatares e badges.
  final Color accentColor;

  // Quantidade de membros online na comunidade.
  final int onlineCount;

  // Total de membros da comunidade.
  final int memberCount;

  // Quantidade de mensagens/notificações não lidas.
  final int unreadCount;

  // Indica se a comunidade exige aprovação do criador para entrada de novos membros.
  final bool isPrivate;

  // Indica se o jogador já enviou um pedido de entrada pendente de aprovação.
  final bool hasPendingJoinRequest;

  // Comunidade verificada: criada por uma conta de loja (mostra o selo ✓).
  final bool isVerified;

  // Canais pertencentes à comunidade.
  final List<CommunityChannel> channels;

  // Membros conhecidos da comunidade.
  final List<CommunityMember> members;

  // Mensagens carregadas no contexto da comunidade/canal.
  final List<CommunityMessage> messages;

  const PlayerStoreCommunity({
    required this.id,
    required this.name,
    required this.initials,
    required this.accentColor,
    required this.onlineCount,
    required this.memberCount,
    required this.channels,
    required this.members,
    required this.messages,
    this.iconUrl,
    this.unreadCount = 0,
    this.isPrivate = false,
    this.hasPendingJoinRequest = false,
    this.isVerified = false,
  });
}

/// Representa uma mensagem individual dentro de uma conversa direta (DM).
class DirectMessageItem {
  // Identificador da mensagem.
  final String id;

  // Nome de quem enviou a mensagem.
  final String senderName;

  // Avatar de quem enviou a mensagem.
  final String senderAvatar;

  // Horário/data formatado da mensagem.
  final String timestamp;

  // Agrupamento de data (ex.: "Today").
  final String dateGroup;

  // Conteúdo textual da mensagem.
  final String text;

  // Indica se a mensagem foi enviada pelo utilizador autenticado.
  final bool isMe;

  const DirectMessageItem({
    required this.id,
    required this.senderName,
    required this.senderAvatar,
    required this.timestamp,
    required this.dateGroup,
    required this.text,
    this.isMe = false,
  });
}

/// Representa uma thread de conversa direta (DM) entre o jogador e outro utilizador.
class DirectMessageThread {
  // Identificador da thread/utilizador.
  final String id;

  // Nome exibido do jogador na DM.
  final String playerName;

  // @username do jogador.
  final String username;

  // URL ou caminho do avatar do jogador.
  final String avatarUrl;

  // Cor indicadora de status (online/offline/em jogo).
  final Color statusColor;

  // Rótulo textual de status.
  final String statusLabel;

  // Jogo de TCG favorito do jogador.
  final String favoriteGame;

  // Horário da última mensagem trocada.
  final String lastTime;

  // Quantidade de mensagens não lidas na conversa.
  final int unreadCount;

  // Histórico de mensagens da DM.
  final List<DirectMessageItem> messages;

  const DirectMessageThread({
    required this.id,
    required this.playerName,
    required this.username,
    required this.avatarUrl,
    required this.statusColor,
    required this.statusLabel,
    required this.favoriteGame,
    required this.lastTime,
    required this.messages,
    this.unreadCount = 0,
  });

  // Prévia da última mensagem exibida na lista de DMs.
  String get lastMessagePreview =>
      messages.isEmpty ? 'Start a conversation' : messages.last.text;
}