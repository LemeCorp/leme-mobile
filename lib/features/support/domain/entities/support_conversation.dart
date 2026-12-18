import 'support_message.dart';

enum SupportConversationStatus { open, closed }

/// Conversa contínua de suporte de um usuário com o time do Leme.
class SupportConversation {
  final String id;
  final SupportConversationStatus status;
  final DateTime? lastMessageAt;
  final int unreadCount;

  /// Em ordem crescente de envio (o backend devolve as últimas 200).
  final List<SupportMessage> messages;

  const SupportConversation({
    required this.id,
    required this.status,
    required this.lastMessageAt,
    required this.unreadCount,
    required this.messages,
  });

  bool get isClosed => status == SupportConversationStatus.closed;

  SupportConversation copyWith({
    SupportConversationStatus? status,
    DateTime? lastMessageAt,
    int? unreadCount,
    List<SupportMessage>? messages,
  }) {
    return SupportConversation(
      id: id,
      status: status ?? this.status,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
      messages: messages ?? this.messages,
    );
  }
}
