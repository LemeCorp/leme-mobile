import 'package:fpdart/fpdart.dart';

import '../../../expenses/domain/entities/expense.dart';
import '../../domain/entities/assistant_draft.dart';
import '../../domain/entities/assistant_failure.dart';
import '../../domain/entities/assistant_history_entry.dart';
import '../../domain/entities/assistant_quota.dart';
import '../../domain/entities/assistant_reply.dart';
import '../../domain/repositories/assistant_repository.dart';
import '../datasources/assistant_remote_datasource.dart';

class AssistantRepositoryImpl implements AssistantRepository {
  final AssistantRemoteDataSource _remoteDataSource;

  AssistantRepositoryImpl(this._remoteDataSource);

  Future<Either<AssistantFailure, T>> _run<T>(
    Future<T> Function() action,
  ) async {
    try {
      return Right(await action());
    } catch (e) {
      return Left(AssistantFailure.from(e));
    }
  }

  @override
  Future<Either<AssistantFailure, AssistantReply>> sendMessage({
    required String message,
    required List<AssistantHistoryEntry> history,
    String? conversationId,
  }) => _run(
    () => _remoteDataSource.sendMessage(
      message: message,
      history: history,
      conversationId: conversationId,
    ),
  );

  @override
  Future<Either<AssistantFailure, Expense?>> confirmAction(
    String actionId, {
    AssistantDraft? edited,
  }) => _run(() => _remoteDataSource.confirmAction(actionId, edited: edited));

  @override
  Future<Either<AssistantFailure, Unit>> cancelAction(String actionId) =>
      _run(() async {
        await _remoteDataSource.cancelAction(actionId);
        return unit;
      });

  @override
  Future<Either<AssistantFailure, AssistantQuota>> getQuota() =>
      _run(_remoteDataSource.getQuota);
}
