import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/entities/support_conversation.dart';
import '../../domain/entities/support_send_result.dart';
import '../../domain/repositories/support_repository.dart';
import '../datasources/support_remote_datasource.dart';

class SupportRepositoryImpl implements SupportRepository {
  final SupportRemoteDataSource _remoteDataSource;

  SupportRepositoryImpl(this._remoteDataSource);

  Future<Either<ApiFailure, T>> _run<T>(
    Future<T> Function() action,
    String fallback,
  ) async {
    try {
      return Right(await action());
    } catch (e) {
      return Left(ApiFailure.from(e, fallback: fallback));
    }
  }

  @override
  Future<Either<ApiFailure, SupportConversation?>> getConversation() => _run(
    () async => (await _remoteDataSource.getConversation())?.toEntity(),
    'Não foi possível carregar as mensagens do suporte',
  );

  @override
  Future<Either<ApiFailure, SupportSendResult>> sendMessage(String text) =>
      _run(
        () async => (await _remoteDataSource.sendMessage(text)).toEntity(),
        'Não foi possível enviar sua mensagem',
      );

  @override
  Future<Either<ApiFailure, void>> markRead() => _run(
    () async {
      await _remoteDataSource.markRead();
    },
    'Não foi possível marcar as mensagens como lidas',
  );
}
