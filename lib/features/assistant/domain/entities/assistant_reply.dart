import 'package:equatable/equatable.dart';

import 'assistant_pending_action.dart';
import 'assistant_quota.dart';

/// Resposta do Timão a uma mensagem.
class AssistantReply extends Equatable {
  final String conversationId;
  final String reply;

  /// Proposta de despesa que espera confirmação; `null` = só conversa.
  final AssistantPendingAction? pendingAction;
  final AssistantQuota? quota;

  const AssistantReply({
    required this.conversationId,
    required this.reply,
    this.pendingAction,
    this.quota,
  });

  @override
  List<Object?> get props => [conversationId, reply, pendingAction, quota];
}
