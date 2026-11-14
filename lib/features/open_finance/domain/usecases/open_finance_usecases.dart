import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/open_finance_bank.dart';
import '../entities/open_finance_credentials.dart';
import '../entities/open_finance_sync.dart';
import '../repositories/open_finance_repository.dart';

class AuthenticateOpenFinanceUseCase {
  final OpenFinanceRepository _repository;

  AuthenticateOpenFinanceUseCase(this._repository);

  Future<Either<ApiFailure, Unit>> execute(
    OpenFinanceCredentials credentials,
  ) => _repository.authenticate(credentials);
}

class RestoreOpenFinanceSessionUseCase {
  final OpenFinanceRepository _repository;

  RestoreOpenFinanceSessionUseCase(this._repository);

  Future<Either<ApiFailure, OpenFinanceCredentials>> execute() =>
      _repository.restoreSession();
}

class GetLinkedBanksUseCase {
  final OpenFinanceRepository _repository;

  GetLinkedBanksUseCase(this._repository);

  Future<Either<ApiFailure, List<OpenFinanceBank>>> execute() =>
      _repository.getLinkedBanks();
}

class LinkOpenFinanceItemUseCase {
  final OpenFinanceRepository _repository;

  LinkOpenFinanceItemUseCase(this._repository);

  Future<Either<ApiFailure, OpenFinanceBank>> execute(String itemId) =>
      _repository.linkItem(itemId);
}

class UnlinkOpenFinanceItemUseCase {
  final OpenFinanceRepository _repository;

  UnlinkOpenFinanceItemUseCase(this._repository);

  Future<Either<ApiFailure, Unit>> execute(String itemId) =>
      _repository.unlinkItem(itemId);
}

class GetOpenFinanceSyncSettingsUseCase {
  final OpenFinanceRepository _repository;

  GetOpenFinanceSyncSettingsUseCase(this._repository);

  Future<OpenFinanceSyncSettings> execute(String accountId) async =>
      (await _repository.getSyncSettings()).fold(
        (_) => const OpenFinanceSyncSettings(),
        (all) => all[accountId] ?? const OpenFinanceSyncSettings(),
      );
}

class SaveOpenFinanceSyncSettingsUseCase {
  final OpenFinanceRepository _repository;

  SaveOpenFinanceSyncSettingsUseCase(this._repository);

  Future<Either<ApiFailure, Unit>> execute(
    String accountId,
    OpenFinanceSyncSettings settings,
  ) => _repository.saveSyncSettings(accountId, settings);
}
