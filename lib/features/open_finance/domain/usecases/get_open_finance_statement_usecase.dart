import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/open_finance_account.dart';
import '../entities/open_finance_statement.dart';
import '../repositories/open_finance_repository.dart';

/// A fatura do mês do cartão destrinchada, item a item, montada pela API com
/// as mesmas regras da sincronização: dá para conferir de onde vem o total.
class GetOpenFinanceStatementUseCase {
  final OpenFinanceRepository _repository;

  GetOpenFinanceStatementUseCase(this._repository);

  Future<Either<ApiFailure, OpenFinanceStatement>> execute(
    OpenFinanceAccount account,
  ) => _repository.getStatement(account.id);
}
