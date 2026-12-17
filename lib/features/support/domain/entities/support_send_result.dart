import 'support_conversation.dart';
import 'support_message.dart';

/// Resposta do envio de uma mensagem: a mensagem gravada e o estado da conversa.
class SupportSendResult {
  final SupportMessage message;
  final String conversationId;
  final SupportConversationStatus conversationStatus;

  const SupportSendResult({
    required this.message,
    required this.conversationId,
    required this.conversationStatus,
  });
}
