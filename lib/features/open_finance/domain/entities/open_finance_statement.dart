import '../services/open_finance_expense_rules.dart';
import 'open_finance_transaction.dart';

/// Um item da fatura do cartão.
class OpenFinanceStatementItem {
  final OpenFinanceTransaction transaction;
  final OpenFinanceCardItemKind kind;

  /// Descrição pronta, com a parcela ("MAGALU (2/10)").
  final String description;

  /// Valor em reais (o convertido, nas compras internacionais), sem sinal.
  final double value;

  /// Final do cartão usado.
  final String cardDigits;

  /// Feito num cartão virtual (ou adicional), não no da conta.
  final bool isVirtualCard;

  const OpenFinanceStatementItem({
    required this.transaction,
    required this.kind,
    required this.description,
    required this.value,
    required this.cardDigits,
    required this.isVirtualCard,
  });
}

/// A fatura do cartão destrinchada: cada item do período, do fechamento
/// deste mês ao do próximo.
class OpenFinanceStatement {
  final DateTime from;
  final DateTime to;

  /// Do mais recente ao mais antigo.
  final List<OpenFinanceStatementItem> items;

  const OpenFinanceStatement({
    required this.from,
    required this.to,
    required this.items,
  });

  double _sum(OpenFinanceCardItemKind kind) => items
      .where((item) => item.kind == kind)
      .fold(0, (sum, item) => sum + item.value);

  /// Compras: as que viram despesas no Leme.
  double get purchases => _sum(OpenFinanceCardItemKind.purchase);

  /// Estornos e cashback: abatem da fatura.
  double get refunds => _sum(OpenFinanceCardItemKind.refund);

  /// Tarifas: cobradas na fatura, mas não viram despesa.
  double get fees => _sum(OpenFinanceCardItemKind.fee);

  /// Pagamentos de fatura no período (normalmente da anterior): ficam fora
  /// do total.
  double get payments => _sum(OpenFinanceCardItemKind.payment);

  /// Total dos itens, como na fatura: compras e tarifas, menos estornos.
  double get total => purchases + fees - refunds;
}
