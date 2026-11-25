import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/open_finance_bank.dart';
import '../entities/open_finance_credentials.dart';
import '../entities/open_finance_session.dart';
import '../entities/open_finance_statement.dart';
import '../entities/open_finance_sync.dart';

/// Open Finance pela API do Leme, que fala com o Pluggy: o login, os bancos
/// vinculados com as contas, a sincronização de gastos e a fatura do cartão.
///
/// O login fica guardado na API, que renova o token do Pluggy sozinha.
/// Quando o Pluggy recusa as credenciais, a sessão acaba e as operações
/// falham com [sessionExpiredCode].
abstract class OpenFinanceRepository {
  /// Sem login guardado, ou com credenciais que o Pluggy recusou.
  static const sessionExpiredCode = 'OPEN_FINANCE_SESSION_EXPIRED';

  /// Banco vinculado que ainda não tem nenhuma conta no Pluggy.
  static const noAccountsCode = 'OPEN_FINANCE_NO_ACCOUNTS';

  /// Confere as credenciais no Pluggy e guarda o login.
  Future<Either<ApiFailure, OpenFinanceSession>> authenticate(
    OpenFinanceCredentials credentials,
  );

  /// Retoma o login guardado, sem ir ao Pluggy.
  Future<Either<ApiFailure, OpenFinanceSession>> restoreSession();

  /// Todos os bancos vinculados, com as contas. Um banco que não existe mais
  /// no Pluggy sai da lista.
  Future<Either<ApiFailure, List<OpenFinanceBank>>> getLinkedBanks();

  /// Busca o banco vinculado com as contas e o guarda entre os vinculados.
  Future<Either<ApiFailure, OpenFinanceBank>> linkItem(String itemId);

  Future<Either<ApiFailure, Unit>> unlinkItem(String itemId);

  /// Sincronização de gastos da conta.
  Future<Either<ApiFailure, OpenFinanceSyncSettings>> getSyncSettings(
    String accountId,
  );

  /// Liga ou desliga a sincronização de gastos da conta.
  Future<Either<ApiFailure, OpenFinanceSyncSettings>> setSyncEnabled(
    String accountId,
    bool enabled,
  );

  /// A fatura do mês do cartão destrinchada.
  Future<Either<ApiFailure, OpenFinanceStatement>> getStatement(
    String accountId,
  );

  /// Leva os gastos do mês das contas ligadas (ou só de [accountId]) para a
  /// lista de despesas.
  Future<Either<ApiFailure, OpenFinanceSyncReport>> sync({String? accountId});
}
