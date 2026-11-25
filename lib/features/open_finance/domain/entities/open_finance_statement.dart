/// O que um item da fatura do cartão é.
enum OpenFinanceCardItemKind {
  /// Compra: vira despesa no Leme.
  purchase,

  /// Estorno, cashback ou outro crédito: abate da fatura.
  refund,

  /// Pagamento da fatura anterior: quita a fatura que já fechou e não entra
  /// no total desta.
  payment,

  /// Pagamento antecipado: o que os pagamentos do período passam da fatura
  /// anterior abate desta, como no app do banco.
  earlyPayment,

  /// Tarifa, anuidade, juros, IOF ou multa, e a devolução deles ("IOF de
  /// volta"): está no total da fatura, mas não é gasto e não vira despesa.
  fee,
}

/// Um item da fatura do cartão.
class OpenFinanceStatementItem {
  final String id;

  /// Dia com que o item entra no Leme (a fatura inteira cai no mês em que
  /// fecha).
  final DateTime date;
  final OpenFinanceCardItemKind kind;

  /// Descrição pronta, com a parcela ("MAGALU (2/10)").
  final String description;

  /// Valor em reais (o convertido, nas compras internacionais), sem sinal.
  /// No pagamento antecipado, só a parte que abate desta fatura.
  final double value;

  /// Quanto o item soma na fatura atual, como no app do banco: positivo o
  /// que cobra, negativo o que abate; zero o pagamento da fatura anterior.
  final double billValue;

  /// Final do cartão usado.
  final String cardDigits;

  /// Feito num cartão virtual (ou adicional), não no da conta.
  final bool isVirtualCard;

  const OpenFinanceStatementItem({
    required this.id,
    required this.date,
    required this.kind,
    required this.description,
    required this.value,
    required this.billValue,
    required this.cardDigits,
    required this.isVirtualCard,
  });
}

/// A fatura do mês do cartão destrinchada pela API, com as mesmas regras da
/// sincronização: cada item e os totais.
class OpenFinanceStatement {
  final DateTime from;
  final DateTime to;

  /// Do mais recente ao mais antigo.
  final List<OpenFinanceStatementItem> items;

  /// Desde quando o Pluggy foi consultado (recua por causa das parcelas) e
  /// quantas transações ele devolveu.
  final DateTime fetchedFrom;
  final int fetchedCount;

  /// Total oficial da fatura, quando o banco manda.
  final double? billTotal;

  /// Compras: viram despesas no Leme.
  final double purchases;

  /// Estornos e cashback: abatem da fatura e das despesas.
  final double refunds;

  /// Pagamentos antecipados: abatem da fatura e das despesas.
  final double earlyPayments;

  /// Tarifas e encargos, menos os devolvidos: estão na fatura, mas não viram
  /// despesa.
  final double fees;

  /// Pagamentos da fatura anterior no período: ficam fora do total.
  final double payments;

  /// A fatura atual, como no app do banco.
  final double total;

  /// O que vai para os gastos do mês: a fatura sem as tarifas.
  final double expensesTotal;

  /// Parcelas que o Pluggy devolveu, mas que ficaram fora do ciclo.
  final int leftOutInstallments;

  /// O JSON de "Copiar transações para diagnóstico".
  final Map<String, Object?> diagnostics;

  /// A fatura no formato do CSV que o app do Nubank exporta.
  final String billCsv;

  const OpenFinanceStatement({
    required this.from,
    required this.to,
    required this.items,
    DateTime? fetchedFrom,
    this.fetchedCount = 0,
    this.billTotal,
    this.purchases = 0,
    this.refunds = 0,
    this.earlyPayments = 0,
    this.fees = 0,
    this.payments = 0,
    this.total = 0,
    this.expensesTotal = 0,
    this.leftOutInstallments = 0,
    this.diagnostics = const {},
    this.billCsv = '',
  }) : fetchedFrom = fetchedFrom ?? from;
}
