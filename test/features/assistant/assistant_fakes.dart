import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_draft.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_failure.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_history_entry.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_pending_action.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_quota.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_reply.dart';
import 'package:finance_app_mobile/features/assistant/domain/repositories/assistant_repository.dart';
import 'package:finance_app_mobile/features/expenses/domain/entities/expense.dart';
import 'package:fpdart/fpdart.dart';

class SentMessage {
  final String message;
  final List<AssistantHistoryEntry> history;
  final String? conversationId;

  SentMessage(this.message, this.history, this.conversationId);
}

class ConfirmCall {
  final String actionId;
  final AssistantDraft? edited;

  ConfirmCall(this.actionId, this.edited);
}

/// Repositório do Timão que responde o que o teste combinar e guarda as chamadas.
class FakeAssistantRepository implements AssistantRepository {
  /// Próximas respostas de `sendMessage`, na ordem.
  final List<Either<AssistantFailure, AssistantReply>> replies = [];
  Either<AssistantFailure, Expense?> confirmResult = const Right(null);
  Either<AssistantFailure, Unit> cancelResult = const Right(unit);
  Either<AssistantFailure, AssistantQuota> quotaResult = const Right(
    AssistantQuota(used: 2, limit: 30, remaining: 28),
  );

  final sent = <SentMessage>[];
  final confirms = <ConfirmCall>[];
  final cancels = <String>[];
  int quotaCalls = 0;

  @override
  Future<Either<AssistantFailure, AssistantReply>> sendMessage({
    required String message,
    required List<AssistantHistoryEntry> history,
    String? conversationId,
  }) async {
    sent.add(SentMessage(message, history, conversationId));
    return replies.removeAt(0);
  }

  @override
  Future<Either<AssistantFailure, Expense?>> confirmAction(
    String actionId, {
    AssistantDraft? edited,
  }) async {
    confirms.add(ConfirmCall(actionId, edited));
    return confirmResult;
  }

  @override
  Future<Either<AssistantFailure, Unit>> cancelAction(String actionId) async {
    cancels.add(actionId);
    return cancelResult;
  }

  @override
  Future<Either<AssistantFailure, AssistantQuota>> getQuota() async {
    quotaCalls++;
    return quotaResult;
  }
}

AssistantPendingAction pendingAction({
  String actionId = 'action-1',
  AssistantDraft draft = const AssistantDraft(
    description: 'Padaria',
    value: 25.5,
    category: 'FOOD',
    paymentMethod: 'PIX',
    date: '2026-12-15',
  ),
  List<String> missingFields = const [],
  AssistantDuplicateWarning? duplicateWarning,
}) => AssistantPendingAction(
  actionId: actionId,
  type: 'create_expense',
  draft: draft,
  missingFields: missingFields,
  duplicateWarning: duplicateWarning,
);

AssistantReply reply(
  String text, {
  AssistantPendingAction? pending,
  AssistantQuota? quota = const AssistantQuota(used: 3, limit: 30),
}) => AssistantReply(
  conversationId: 'conversation-1',
  reply: text,
  pendingAction: pending,
  quota: quota,
);
