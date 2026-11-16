import '../services/open_finance_expense_rules.dart';
import 'open_finance_bill.dart';
import 'open_finance_transaction.dart';

/// Um item da fatura do cartão.
class OpenFinanceStatementItem {
  final OpenFinanceTransaction transaction;
  final OpenFinanceCardItemKind kind;

  /// Descrição pronta, com a parcela ("MAGALU (2/10)").
  final String description;

  /// Valor em reais (o convertido, nas compras internacionais), sem sinal.
  /// No pagamento antecipado, só a parte que abate desta fatura.
  final double value;

  /// Final do cartão usado.
  final String cardDigits;

  /// Feito num cartão virtual (ou adicional), não no da conta.
  final bool isVirtualCard;

  /// Quanto o item soma na fatura atual, como no app do banco: positivo o
  /// que cobra, negativo o que abate (estorno, tarifa devolvida, pagamento
  /// antecipado); zero o pagamento da fatura anterior.
  final double billValue;

  OpenFinanceStatementItem({
    required this.transaction,
    required this.kind,
    required this.description,
    required this.value,
    required this.cardDigits,
    required this.isVirtualCard,
    double? billValue,
  }) : billValue = billValue ?? _billValueOf(kind, value);

  static double _billValueOf(OpenFinanceCardItemKind kind, double value) =>
      switch (kind) {
        OpenFinanceCardItemKind.purchase ||
        OpenFinanceCardItemKind.fee => value,
        OpenFinanceCardItemKind.refund ||
        OpenFinanceCardItemKind.earlyPayment => -value,
        OpenFinanceCardItemKind.payment => 0,
      };
}

/// A fatura do cartão destrinchada: cada item do período, do fechamento
/// deste mês ao do próximo.
class OpenFinanceStatement {
  final DateTime from;
  final DateTime to;

  /// Do mais recente ao mais antigo.
  final List<OpenFinanceStatementItem> items;

  /// Desde quando o Pluggy foi consultado (recua por causa das parcelas).
  final DateTime fetchedFrom;

  /// Tudo o que o Pluggy devolveu desde [fetchedFrom], no ciclo ou não.
  final List<OpenFinanceTransaction> fetched;

  /// A fatura oficial deste ciclo no Pluggy (`GET /bills`), quando o banco
  /// manda: é o total dela que a soma dos itens tem que reproduzir.
  final OpenFinanceBill? bill;

  const OpenFinanceStatement({
    required this.from,
    required this.to,
    required this.items,
    DateTime? fetchedFrom,
    this.fetched = const [],
    this.bill,
  }) : fetchedFrom = fetchedFrom ?? from;

  /// Total oficial da fatura, quando o banco manda.
  double? get billTotal => bill?.totalAmount;

  /// Parcelas que o Pluggy devolveu, mas que a seleção deixou fora do
  /// ciclo: é onde uma parcela da fatura pode estar se perdendo.
  List<OpenFinanceTransaction> get leftOutInstallments {
    final inCycle = {for (final item in items) item.transaction.id};
    return [
      for (final transaction in fetched)
        if (transaction.isInstallment && !inCycle.contains(transaction.id))
          transaction,
    ]..sort((a, b) => b.date.compareTo(a.date));
  }

  double _sum(OpenFinanceCardItemKind kind) => items
      .where((item) => item.kind == kind)
      .fold(0, (sum, item) => sum + item.value);

  double _billSum(OpenFinanceCardItemKind kind) => items
      .where((item) => item.kind == kind)
      .fold(0, (sum, item) => sum + item.billValue);

  /// Compras: viram despesas no Leme.
  double get purchases => _sum(OpenFinanceCardItemKind.purchase);

  /// Estornos e cashback: abatem da fatura e das despesas.
  double get refunds => _sum(OpenFinanceCardItemKind.refund);

  /// Pagamentos antecipados: abatem da fatura e das despesas.
  double get earlyPayments => _sum(OpenFinanceCardItemKind.earlyPayment);

  /// Tarifas e encargos, menos os devolvidos: estão na fatura, mas não
  /// viram despesa.
  double get fees => _billSum(OpenFinanceCardItemKind.fee);

  /// Pagamentos da fatura anterior no período: ficam fora do total.
  double get payments => _sum(OpenFinanceCardItemKind.payment);

  /// A fatura atual, como no app do banco: compras e tarifas, menos estornos
  /// e pagamentos antecipados.
  double get total => items.fold(0, (sum, item) => sum + item.billValue);

  /// O que vai para os gastos do mês: a fatura sem as tarifas.
  double get expensesTotal => purchases - refunds - earlyPayments;
}
