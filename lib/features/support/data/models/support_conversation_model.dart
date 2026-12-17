import '../../domain/entities/support_conversation.dart';
import 'support_message_model.dart';

class SupportConversationModel {
  final String id;
  final String status;
  final DateTime? lastMessageAt;
  final int unreadCount;
  final List<SupportMessageModel> messages;

  const SupportConversationModel({
    required this.id,
    required this.status,
    required this.lastMessageAt,
    required this.unreadCount,
    required this.messages,
  });

  factory SupportConversationModel.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'] as List<dynamic>? ?? const [];
    final rawLastMessageAt = json['lastMessageAt'] as String?;
    return SupportConversationModel(
      id: json['id'] as String? ?? '',
      status: (json['status'] as String? ?? 'OPEN').toUpperCase(),
      lastMessageAt:
          rawLastMessageAt == null ? null : DateTime.parse(rawLastMessageAt),
      unreadCount: json['unreadCount'] as int? ?? 0,
      messages: rawMessages
          .whereType<Map<String, dynamic>>()
          .map(SupportMessageModel.fromJson)
          .toList(growable: false),
    );
  }

  SupportConversation toEntity() {
    return SupportConversation(
      id: id,
      status: status == 'CLOSED'
          ? SupportConversationStatus.closed
          : SupportConversationStatus.open,
      lastMessageAt: lastMessageAt,
      unreadCount: unreadCount,
      messages: messages.map((message) => message.toEntity()).toList(growable: false),
    );
  }
}
