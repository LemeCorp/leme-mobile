/// Fatura de um cartão de crédito no Pluggy (`GET /bills`).
class OpenFinanceBill {
  final String id;

  /// Vencimento.
  final DateTime dueDate;

  /// Dia em que a fatura fechou; nulo quando o banco não manda (em alguns,
  /// na fatura ainda aberta).
  final DateTime? closeDate;

  /// Total da fatura, como o banco informa.
  final double totalAmount;

  /// Moeda de [totalAmount], ex.: "BRL".
  final String? currencyCode;
  final double? minimumPayment;

  /// Encargos da fatura (IOF, juros): parte do total que pode não aparecer
  /// entre as transações.
  final double financeCharges;

  const OpenFinanceBill({
    required this.id,
    required this.dueDate,
    required this.totalAmount,
    this.closeDate,
    this.currencyCode,
    this.minimumPayment,
    this.financeCharges = 0,
  });
}
