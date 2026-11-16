import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/entities/open_finance_bank.dart';
import '../../domain/entities/open_finance_credentials.dart';
import '../../domain/entities/open_finance_session.dart';
import '../../domain/entities/open_finance_statement.dart';
import '../../domain/entities/open_finance_sync.dart';
import '../../domain/repositories/open_finance_repository.dart';
import '../datasources/open_finance_remote_datasource.dart';

/// As mensagens e os códigos de erro (inclusive o da sessão expirada) vêm
/// da API; sem resposta dela, vale a mensagem de cada operação.
class OpenFinanceRepositoryImpl implements OpenFinanceRepository {
  final OpenFinanceRemoteDataSource _remote;

  OpenFinanceRepositoryImpl(this._remote);

  @override
  Future<Either<ApiFailure, OpenFinanceSession>> authenticate(
    OpenFinanceCredentials credentials,
  ) => _run(
    () async => (await _remote.login(credentials)).toEntity(),
    fallback: 'Não foi possível entrar no Open Finance.',
  );

  @override
  Future<Either<ApiFailure, OpenFinanceSession>> restoreSession() => _run(
    () async => (await _remote.getSession()).toEntity(),
    fallback:
        'Sua sessão do Open Finance expirou. Entre de novo com o Client ID e '
        'o Client Secret.',
  );

  @override
  Future<Either<ApiFailure, List<OpenFinanceBank>>> getLinkedBanks() => _run(
    () async => [
      for (final bank in await _remote.getBanks()) bank.toEntity(),
    ],
    fallback: 'Não foi possível carregar as contas.',
  );

  @override
  Future<Either<ApiFailure, OpenFinanceBank>> linkItem(String itemId) => _run(
    () async => (await _remote.linkBank(itemId)).toEntity(),
    fallback: 'Não foi possível adicionar o banco vinculado.',
  );

  @override
  Future<Either<ApiFailure, Unit>> unlinkItem(String itemId) => _run(
    () async {
      await _remote.unlinkBank(itemId);
      return unit;
    },
    fallback: 'Não foi possível remover o banco vinculado.',
  );

  @override
  Future<Either<ApiFailure, OpenFinanceSyncSettings>> getSyncSettings(
    String accountId,
  ) => _run(
    () async => (await _remote.getSyncSettings(accountId)).toEntity(),
    fallback: 'Não foi possível ler as configurações do Open Finance.',
  );

  @override
  Future<Either<ApiFailure, OpenFinanceSyncSettings>> setSyncEnabled(
    String accountId,
    bool enabled,
  ) => _run(
    () async => (await _remote.setSyncEnabled(accountId, enabled)).toEntity(),
    fallback: 'Não foi possível salvar as configurações do Open Finance.',
  );

  @override
  Future<Either<ApiFailure, OpenFinanceStatement>> getStatement(
    String accountId,
  ) => _run(
    () async => (await _remote.getStatement(accountId)).toEntity(),
    fallback: 'Não foi possível buscar as transações.',
  );

  @override
  Future<Either<ApiFailure, OpenFinanceSyncReport>> sync({
    String? accountId,
  }) => _run(
    () async => (await _remote.sync(accountId: accountId)).toEntity(),
    fallback: 'Não foi possível sincronizar os gastos.',
  );

  Future<Either<ApiFailure, T>> _run<T>(
    Future<T> Function() action, {
    required String fallback,
  }) async {
    try {
      return Right(await action());
    } catch (error) {
      return Left(ApiFailure.from(error, fallback: fallback));
    }
  }
}
