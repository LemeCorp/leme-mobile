import 'package:fpdart/fpdart.dart';

import '../../../expenses/domain/entities/expense.dart';
import '../entities/assistant_draft.dart';
import '../entities/assistant_failure.dart';
import '../entities/assistant_history_entry.dart';
import '../entities/assistant_quota.dart';
import '../entities/assistant_reply.dart';
import '../repositories/assistant_repository.dart';

class SendAssistantMessageUseCase {
  final AssistantRepository _repository;

  SendAssistantMessageUseCase(this._repository);

  /// Manda [message] com as últimas falas ([AssistantHistoryEntry.maxEntries]).
  Future<Either<AssistantFailure, AssistantReply>> call({
    required String message,
    required List<AssistantHistoryEntry> history,
    String? conversationId,
  }) {
    final recent = history.length > AssistantHistoryEntry.maxEntries
        ? history.sublist(history.length - AssistantHistoryEntry.maxEntries)
        : history;
    return _repository.sendMessage(
      message: message,
      history: recent,
      conversationId: conversationId,
    );
  }
}

class ConfirmAssistantActionUseCase {
  final AssistantRepository _repository;

  ConfirmAssistantActionUseCase(this._repository);

  Future<Either<AssistantFailure, Expense?>> call(
    String actionId, {
    AssistantDraft? edited,
  }) => _repository.confirmAction(actionId, edited: edited);
}

class CancelAssistantActionUseCase {
  final AssistantRepository _repository;

  CancelAssistantActionUseCase(this._repository);

  Future<Either<AssistantFailure, Unit>> call(String actionId) =>
      _repository.cancelAction(actionId);
}

class GetAssistantQuotaUseCase {
  final AssistantRepository _repository;

  GetAssistantQuotaUseCase(this._repository);

  Future<Either<AssistantFailure, AssistantQuota>> call() =>
      _repository.getQuota();
}
