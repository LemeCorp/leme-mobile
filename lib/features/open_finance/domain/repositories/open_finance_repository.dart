import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/open_finance_bank.dart';
import '../entities/open_finance_bill.dart';
import '../entities/open_finance_credentials.dart';
import '../entities/open_finance_sync.dart';
import '../entities/open_finance_transaction.dart';

/// Sessão no Pluggy e os bancos vinculados com as contas de cada um.
///
/// O login fica guardado no aparelho: o token vence em 2 horas e é renovado
/// sozinho com as credenciais guardadas. Quando o Pluggy recusa as
/// credenciais, a sessão acaba e as operações falham com
/// [sessionExpiredCode].
///
/// O Pluggy não lista os bancos vinculados de contas Meu Pluggy, então os
/// IDs informados também ficam guardados, por Client ID.
abstract class OpenFinanceRepository {
  /// Sem sessão guardada, ou com credenciais que o Pluggy recusou.
  static const sessionExpiredCode = 'OPEN_FINANCE_SESSION_EXPIRED';

  /// Banco vinculado que ainda não tem nenhuma conta no Pluggy.
  static const noAccountsCode = 'OPEN_FINANCE_NO_ACCOUNTS';

  /// Confere as credenciais no Pluggy e guarda o login e o token.
  Future<Either<ApiFailure, Unit>> authenticate(
    OpenFinanceCredentials credentials,
  );

  /// Retoma o login guardado no aparelho, sem ir ao Pluggy.
  Future<Either<ApiFailure, OpenFinanceCredentials>> restoreSession();

  /// Todos os bancos vinculados guardados, com as contas. Um banco que não
  /// existe mais no Pluggy sai da lista.
  Future<Either<ApiFailure, List<OpenFinanceBank>>> getLinkedBanks();

  /// Busca o banco vinculado com as contas e o guarda entre os vinculados.
  Future<Either<ApiFailure, OpenFinanceBank>> linkItem(String itemId);

  Future<Either<ApiFailure, Unit>> unlinkItem(String itemId);

  /// Transações da conta entre [from] e [to] (dias inteiros).
  Future<Either<ApiFailure, List<OpenFinanceTransaction>>> getTransactions(
    String accountId, {
    required DateTime from,
    required DateTime to,
  });

  /// Faturas de uma conta de cartão de crédito, com o total oficial e o
  /// dia do fechamento de cada uma.
  Future<Either<ApiFailure, List<OpenFinanceBill>>> getBills(String accountId);

  /// Categorias do Pluggy, com os nomes em português.
  Future<Either<ApiFailure, List<OpenFinanceCategory>>> getCategories();

  /// Sincronização de gastos de cada conta, guardada no aparelho.
  Future<Either<ApiFailure, Map<String, OpenFinanceSyncSettings>>>
  getSyncSettings();

  Future<Either<ApiFailure, Unit>> saveSyncSettings(
    String accountId,
    OpenFinanceSyncSettings settings,
  );
}
