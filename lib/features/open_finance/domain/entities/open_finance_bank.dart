import 'open_finance_account.dart';

/// Banco vinculado no Pluggy (um item) com as contas que vieram dele, como
/// a conta corrente e o cartão de crédito do mesmo banco.
class OpenFinanceBank {
  final String itemId;

  /// Nome do banco, ex.: "Nubank". Nos bancos que vêm pelo MeuPluggy, sai
  /// das contas, porque o conector é o próprio MeuPluggy.
  final String name;

  /// Conector do Pluggy por onde o banco chega, ex.: "MeuPluggy".
  final String connectorName;

  /// Cor da marca em hex, sem "#" (ex.: "820ad1"). Nem todo conector manda.
  final String? primaryColor;

  /// Status do item no Pluggy: `UPDATED`, `UPDATING`, `LOGIN_ERROR`,
  /// `OUTDATED`, `WAITING_USER_INPUT`…
  final String? status;

  /// Última sincronização do Pluggy com o banco.
  final DateTime? lastUpdatedAt;
  final List<OpenFinanceAccount> accounts;

  const OpenFinanceBank({
    required this.itemId,
    required this.name,
    required this.connectorName,
    required this.accounts,
    this.primaryColor,
    this.status,
    this.lastUpdatedAt,
  });

  bool get isUpToDate => status == null || status == 'UPDATED';

  /// O banco chega por outro conector (ex.: Nubank pelo MeuPluggy).
  bool get isViaAggregator => connectorName != name;

  /// Soma dos saldos das contas (sem os cartões).
  double get accountsBalance => accounts
      .where((account) => !account.isCreditCard)
      .fold(0, (sum, account) => sum + account.balance);

  /// Soma das faturas atuais dos cartões.
  double get creditCardsBalance => accounts
      .where((account) => account.isCreditCard)
      .fold(0, (sum, account) => sum + account.balance);
}
