import 'package:fpdart/fpdart.dart';

import '../../../expenses/domain/entities/expense.dart';
import '../entities/assistant_draft.dart';
import '../entities/assistant_failure.dart';
import '../entities/assistant_history_entry.dart';
import '../entities/assistant_quota.dart';
import '../entities/assistant_reply.dart';

abstract class AssistantRepository {
  Future<Either<AssistantFailure, AssistantReply>> sendMessage({
    required String message,
    required List<AssistantHistoryEntry> history,
    String? conversationId,
  });

  /// Devolve a despesa criada (`null` se o servidor não a enviou).
  Future<Either<AssistantFailure, Expense?>> confirmAction(
    String actionId, {
    AssistantDraft? edited,
  });

  Future<Either<AssistantFailure, Unit>> cancelAction(String actionId);

  Future<Either<AssistantFailure, AssistantQuota>> getQuota();
}
