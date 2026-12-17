import '../../domain/entities/support_conversation.dart';
import '../../domain/entities/support_send_result.dart';
import 'support_message_model.dart';

class SupportSendResultModel {
  final SupportMessageModel message;
  final String conversationId;
  final String conversationStatus;

  const SupportSendResultModel({
    required this.message,
    required this.conversationId,
    required this.conversationStatus,
  });

  factory SupportSendResultModel.fromJson(Map<String, dynamic> json) {
    final conversation =
        json['conversation'] as Map<String, dynamic>? ?? const {};
    return SupportSendResultModel(
      message: SupportMessageModel.fromJson(
        json['message'] as Map<String, dynamic>? ?? const {},
      ),
      conversationId: conversation['id'] as String? ?? '',
      conversationStatus:
          (conversation['status'] as String? ?? 'OPEN').toUpperCase(),
    );
  }

  SupportSendResult toEntity() {
    return SupportSendResult(
      message: message.toEntity(),
      conversationId: conversationId,
      conversationStatus: conversationStatus == 'CLOSED'
          ? SupportConversationStatus.closed
          : SupportConversationStatus.open,
    );
  }
}
