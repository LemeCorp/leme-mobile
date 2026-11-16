import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_transaction.dart';

/// A fatura do Nubank que vence em 04/12/2026 (fecha 27/11), do CSV que o
/// app do banco exporta, como o Pluggy manda: compras positivas, créditos
/// negativos, parcelas datadas no primeiro dia da fatura (28/10). Nomes de
/// lojas e pessoas trocados; datas e valores são os do CSV.
///
/// No app do Nubank a fatura atual é R$ 5.407,21; os itens somam 5.407,19:
/// compras 5.739,17 + IOF 6,17 − IOF de volta 6,17 − estorno 86,98 −
/// pagamentos antecipados 245,00 (95 + 150). O pagamento de 7.169,71 quita
/// a fatura anterior e fica de fora.
abstract final class NubankBillFixture {
  /// Total da fatura anterior (vencida em 04/11), que o pagamento de
  /// 7.169,71 quita.
  static const previousBill = 7169.71;

  /// A fatura atual no app do Nubank.
  static const currentBill = 5407.21;

  /// A soma dos itens do CSV.
  static const itemsTotal = 5407.19;

  /// O mês do vencimento, que o Pluggy põe em cada item.
  static const dueMonth = '2026-12';

  /// Com [billIds], as parcelas levam o `billId` desta fatura e o pagamento
  /// de 7.169,71 o da anterior, que ele quita.
  static List<OpenFinanceTransaction> transactions(
    String accountId, {
    bool billIds = false,
  }) => [
    for (final row in _rows)
      OpenFinanceTransaction(
        id: row.id,
        accountId: accountId,
        description: row.description,
        amount: row.amount,
        date: row.date,
        operationType: row.op,
        installmentNumber: row.installment?.$1,
        totalInstallments: row.installment?.$2,
        // Como no Pluggy: o mês da fatura em cada item, e a data do CSV é a
        // do lançamento.
        billForecastDate: dueMonth,
        billPostDate: row.date,
        billId: !billIds
            ? null
            : row.amount == -previousBill
            ? 'fatura-out'
            : row.installment != null
            ? 'fatura-nov'
            : null,
      ),
  ];
}

typedef _Row = ({
  String id,
  DateTime date,
  String description,
  double amount,
  String? op,
  (int, int)? installment,
});

_Row _row(
  String id,
  DateTime date,
  String description,
  double amount, {
  String? op,
  (int, int)? installment,
}) => (
  id: id,
  date: date,
  description: description,
  amount: amount,
  op: op,
  installment: installment,
);

final _rows = [
  _row('nu-01', DateTime(2026, 11, 14), 'Compra 01', 88.00, op: 'PAGAMENTO'),
  _row(
    'nu-02',
    DateTime(2026, 11, 14),
    'Compra 02 - Parcela 1/12',
    124.13,
    op: 'PAGAMENTO',
    installment: (1, 12),
  ),
  _row(
    'nu-03',
    DateTime(2026, 11, 13),
    'IOF de compra internacional',
    4.10,
    op: 'OUTROS',
  ),
  _row(
    'nu-04',
    DateTime(2026, 11, 13),
    'IOF de volta de Loja internacional',
    -4.10,
    op: 'PAGAMENTO',
  ),
  _row('nu-05', DateTime(2026, 11, 13), 'Compra 03', 117.38, op: 'PAGAMENTO'),
  _row(
    'nu-06',
    DateTime(2026, 11, 12),
    'IOF de volta de Loja internacional',
    -0.90,
    op: 'PAGAMENTO',
  ),
  _row(
    'nu-07',
    DateTime(2026, 11, 12),
    'IOF de compra internacional',
    0.90,
    op: 'OUTROS',
  ),
  _row('nu-08', DateTime(2026, 11, 12), 'Compra 04', 18.88, op: 'PAGAMENTO'),
  _row('nu-09', DateTime(2026, 11, 12), 'Compra 05', 25.77, op: 'PAGAMENTO'),
  _row(
    'nu-10',
    DateTime(2026, 11, 10),
    'Pagamento recebido',
    -150.00,
    op: 'PAGAMENTO',
  ),
  _row('nu-11', DateTime(2026, 11, 8), 'Compra 06', 67.51, op: 'PAGAMENTO'),
  _row('nu-12', DateTime(2026, 11, 5), 'Compra 07', 38.75, op: 'PAGAMENTO'),
  _row('nu-13', DateTime(2026, 11, 4), 'Compra 08', 62.65, op: 'PAGAMENTO'),
  _row(
    'nu-14',
    DateTime(2026, 11, 4),
    'Compra 09 - 1/2',
    55.05,
    op: 'PAGAMENTO',
    installment: (1, 2),
  ),
  _row('nu-15', DateTime(2026, 11, 4), 'Compra 10', 150.00, op: 'PAGAMENTO'),
  _row(
    'nu-16',
    DateTime(2026, 11, 4),
    'Compra 11 - Parcela 1/2',
    75.00,
    op: 'PAGAMENTO',
    installment: (1, 2),
  ),
  _row('nu-17', DateTime(2026, 11, 3), 'Compra 12', 6.30, op: 'PAGAMENTO'),
  _row(
    'nu-18',
    DateTime(2026, 11, 3),
    'Compra 13 - Parcela 1/2',
    87.50,
    op: 'PAGAMENTO',
    installment: (1, 2),
  ),
  _row('nu-19', DateTime(2026, 11, 1), 'Compra 14', 142.86, op: 'PAGAMENTO'),
  _row('nu-20', DateTime(2026, 10, 31), 'Compra 15', 30.00, op: 'PAGAMENTO'),
  _row('nu-21', DateTime(2026, 10, 31), 'Compra 16', 87.35, op: 'PAGAMENTO'),
  _row('nu-22', DateTime(2026, 10, 30), 'Estorno de compra (Loja)', -86.98),
  _row('nu-23', DateTime(2026, 10, 30), 'Compra 17', 81.89, op: 'PAGAMENTO'),
  _row(
    'nu-24',
    DateTime(2026, 10, 29),
    'IOF de volta de Loja internacional',
    -1.17,
    op: 'PAGAMENTO',
  ),
  _row(
    'nu-25',
    DateTime(2026, 10, 29),
    'IOF de compra internacional',
    1.17,
    op: 'OUTROS',
  ),
  _row('nu-26', DateTime(2026, 10, 29), 'Compra 18', 33.62, op: 'PAGAMENTO'),
  _row('nu-27', DateTime(2026, 10, 29), 'Compra 19', 169.00, op: 'PAGAMENTO'),
  _row('nu-28', DateTime(2026, 10, 29), 'Compra 20', 24.99, op: 'PAGAMENTO'),
  _row(
    'nu-29',
    DateTime(2026, 10, 28),
    'Pagamento recebido',
    -95.00,
    op: 'PAGAMENTO',
  ),
  _row(
    'nu-30',
    DateTime(2026, 10, 28),
    'Pagamento recebido',
    -7169.71,
    op: 'PAGAMENTO_FATURA',
  ),
  _row(
    'nu-31',
    DateTime(2026, 10, 28),
    'Compra 21 - Parcela 2/2',
    61.50,
    op: 'PAGAMENTO',
    installment: (2, 2),
  ),
  _row(
    'nu-32',
    DateTime(2026, 10, 28),
    'Compra 22 - Parcela 2/2',
    101.50,
    op: 'PAGAMENTO',
    installment: (2, 2),
  ),
  _row(
    'nu-33',
    DateTime(2026, 10, 28),
    'Compra 23 - Parcela 4/6',
    63.48,
    op: 'PAGAMENTO',
    installment: (4, 6),
  ),
  _row('nu-34', DateTime(2026, 10, 28), 'Compra 24', 14.96, op: 'PAGAMENTO'),
  _row(
    'nu-35',
    DateTime(2026, 10, 28),
    'Compra 25 - Parcela 10/12',
    119.00,
    op: 'PAGAMENTO',
    installment: (10, 12),
  ),
  _row(
    'nu-36',
    DateTime(2026, 10, 28),
    'Compra 26 - Parcela 2/6',
    68.33,
    op: 'PAGAMENTO',
    installment: (2, 6),
  ),
  _row(
    'nu-37',
    DateTime(2026, 10, 28),
    'Compra 27 - Parcela 9/10',
    1186.29,
    op: 'PAGAMENTO',
    installment: (9, 10),
  ),
  _row(
    'nu-38',
    DateTime(2026, 10, 28),
    'Compra 28 - Parcela 12/12',
    791.58,
    op: 'PAGAMENTO',
    installment: (12, 12),
  ),
  _row(
    'nu-39',
    DateTime(2026, 10, 28),
    'Compra 29 - Parcela 2/3',
    50.68,
    op: 'PAGAMENTO',
    installment: (2, 3),
  ),
  _row(
    'nu-40',
    DateTime(2026, 10, 28),
    'Compra 30 - Parcela 6/6',
    144.91,
    op: 'PAGAMENTO',
    installment: (6, 6),
  ),
  _row(
    'nu-41',
    DateTime(2026, 10, 28),
    'Compra 31 - 2/2',
    57.95,
    op: 'PAGAMENTO',
    installment: (2, 2),
  ),
  _row(
    'nu-42',
    DateTime(2026, 10, 28),
    'Compra 32 - Parcela 3/3',
    99.93,
    op: 'PAGAMENTO',
    installment: (3, 3),
  ),
  _row(
    'nu-43',
    DateTime(2026, 10, 28),
    'Compra 33 - Parcela 5/5',
    99.99,
    op: 'PAGAMENTO',
    installment: (5, 5),
  ),
  _row(
    'nu-44',
    DateTime(2026, 10, 28),
    'Compra 34 - Parcela 12/12',
    288.11,
    op: 'PAGAMENTO',
    installment: (12, 12),
  ),
  _row(
    'nu-45',
    DateTime(2026, 10, 28),
    'Compra 35 - Parcela 4/10',
    4.86,
    op: 'PAGAMENTO',
    installment: (4, 10),
  ),
  _row(
    'nu-46',
    DateTime(2026, 10, 28),
    'Compra 36 - Parcela 12/12',
    327.90,
    op: 'PAGAMENTO',
    installment: (12, 12),
  ),
  _row(
    'nu-47',
    DateTime(2026, 10, 28),
    'Compra 37 - Parcela 3/5',
    5.59,
    op: 'PAGAMENTO',
    installment: (3, 5),
  ),
  _row(
    'nu-48',
    DateTime(2026, 10, 28),
    'Compra 38 - Parcela 12/12',
    249.91,
    op: 'PAGAMENTO',
    installment: (12, 12),
  ),
  _row(
    'nu-49',
    DateTime(2026, 10, 28),
    'Compra 39 - 2/4',
    171.77,
    op: 'PAGAMENTO',
    installment: (2, 4),
  ),
  _row(
    'nu-50',
    DateTime(2026, 10, 28),
    'Compra 40 - Parcela 3/3',
    54.93,
    op: 'PAGAMENTO',
    installment: (3, 3),
  ),
  _row(
    'nu-51',
    DateTime(2026, 10, 28),
    'Compra 41 - Parcela 2/4',
    14.71,
    op: 'PAGAMENTO',
    installment: (2, 4),
  ),
  _row(
    'nu-52',
    DateTime(2026, 10, 28),
    'Compra 42 - Parcela 4/4',
    10.66,
    op: 'PAGAMENTO',
    installment: (4, 4),
  ),
  _row(
    'nu-53',
    DateTime(2026, 10, 28),
    'Compra 43 - Parcela 4/12',
    264.00,
    op: 'PAGAMENTO',
    installment: (4, 12),
  ),
];
