import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/open_finance_sync.dart';
import '../repositories/open_finance_repository.dart';

/// Leva os gastos do mês das contas com a sincronização ligada para a lista
/// de despesas do Leme. Quem faz é a API: busca no Pluggy, aplica as regras
/// de despesa, liga cada compra a um cartão do Leme e importa. Rodar de novo
/// é seguro: a mesma transação nunca entra duas vezes.
class SyncOpenFinanceExpensesUseCase {
  final OpenFinanceRepository _repository;

  SyncOpenFinanceExpensesUseCase(this._repository);

  /// Sincroniza todas as contas ligadas, ou só [accountId].
  Future<Either<ApiFailure, OpenFinanceSyncReport>> execute({
    String? accountId,
  }) => _repository.sync(accountId: accountId);
}
