import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_bill.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_transaction.dart';
import 'package:finance_app_mobile/features/open_finance/domain/services/open_finance_card_cycle.dart';
import 'package:flutter_test/flutter_test.dart';

/// A fatura que fechou em 03/11 (fechamento no dia 3).
final _from = DateTime(2026, 10, 4);
final _to = DateTime(2026, 11, 3);

OpenFinanceTransaction _tx(
  String id,
  DateTime date, {
  int? installment,
  int? installments,
  String? forecast,
  DateTime? posted,
  String? billId,
}) => OpenFinanceTransaction(
  id: id,
  accountId: 'acc',
  description: 'Compra $id',
  amount: 100,
  date: date,
  installmentNumber: installment,
  totalInstallments: installments,
  billForecastDate: forecast,
  billPostDate: posted,
  billId: billId,
);

List<String> _ids(List<OpenFinanceTransaction> list) => [
  for (final t in list) t.id,
];

Map<String, DateTime> _dates(List<OpenFinanceTransaction> list) => {
  for (final t in list) t.id: t.date,
};

List<OpenFinanceTransaction> _select(List<OpenFinanceTransaction> all) =>
    OpenFinanceCardCycle.select(all, from: _from, to: _to);

void main() {
  test('a busca recua 24 meses a partir do início da fatura', () {
    expect(OpenFinanceCardCycle.fetchFrom(_from), DateTime(2024, 10, 4));
  });

  test('a busca curta é só a fatura, desde o dia do fechamento anterior', () {
    expect(OpenFinanceCardCycle.shortFetchFrom(_from), DateTime(2026, 10, 3));
    // Fechamento 27: de 27/10 a 27/11.
    expect(
      OpenFinanceCardCycle.shortFetchFrom(DateTime(2026, 10, 28)),
      DateTime(2026, 10, 27),
    );
    expect(
      OpenFinanceCardCycle.shortFetchFrom(DateTime(2026, 11, 1)),
      DateTime(2026, 10, 31),
    );
  });

  group('períodos pelo histórico de faturas (Nubank: fecha 7 dias antes do '
      'vencimento, dia 4)', () {
    final bills = [
      OpenFinanceBill(
        id: 'set',
        dueDate: DateTime(2026, 10, 5), // dia 4 caiu no domingo
        closeDate: DateTime(2026, 9, 27),
        totalAmount: 6584.50,
      ),
      OpenFinanceBill(
        id: 'out',
        dueDate: DateTime(2026, 11, 4),
        closeDate: DateTime(2026, 10, 28),
        totalAmount: 7169.71,
      ),
    ];

    test('a do mês vai do fechamento anterior à véspera do dela; a que ainda '
        'não fechou segue o padrão (vence 04/12, fecha 27/11)', () {
      final (:periods, :current) = OpenFinanceCardCycle.periodsFromBills(
        bills,
        today: DateTime(2026, 11, 15),
      )!;

      expect(periods[current], (
        from: DateTime(2026, 10, 28),
        to: DateTime(2026, 11, 26),
        dueMonth: '2026-12',
      ));
      expect(periods[current - 1], (
        from: DateTime(2026, 9, 27),
        to: DateTime(2026, 10, 27),
        dueMonth: '2026-11',
      ));
      expect(periods[current + 1].from, DateTime(2026, 11, 27));
    });

    test('depois do fechamento, a do mês é a que fechou nele', () {
      final (:periods, :current) = OpenFinanceCardCycle.periodsFromBills(
        bills,
        today: DateTime(2026, 10, 30),
      )!;

      expect(periods[current].dueMonth, '2026-11');
    });

    test('sem fatura com data de fechamento, não há histórico', () {
      expect(
        OpenFinanceCardCycle.periodsFromBills([
          OpenFinanceBill(
            id: 'x',
            dueDate: DateTime(2026, 11, 4),
            totalAmount: 100,
          ),
        ], today: DateTime(2026, 11, 15)),
        isNull,
      );
    });

    test('o item é da fatura pelo mês dela no Pluggy; sem ele, pelo dia do '
        'lançamento', () {
      OpenFinanceTransaction tx(
        String id,
        DateTime date, {
        String? forecast,
        DateTime? posted,
      }) => OpenFinanceTransaction(
        id: id,
        accountId: 'acc',
        description: id,
        amount: 10,
        date: date,
        billForecastDate: forecast,
        billPostDate: posted,
      );

      final items = OpenFinanceCardCycle.inPeriod(
        [
          // Compra de 27/10 à noite, lançada em 28/10: é desta.
          tx(
            'extrabom',
            DateTime(2026, 10, 27),
            forecast: '2026-12',
            posted: DateTime(2026, 10, 28),
          ),
          // Lançada no dia do fechamento: já é da seguinte.
          tx('rca-10', DateTime(2026, 11, 28), forecast: '2027-01'),
          tx('anterior', DateTime(2026, 10, 27), forecast: '2026-11'),
          tx('sem-pista', DateTime(2026, 11, 3), posted: DateTime(2026, 11, 4)),
          tx('sem-pista-fora', DateTime(2026, 11, 27)),
        ],
        from: DateTime(2026, 10, 28),
        to: DateTime(2026, 11, 26),
        dueMonth: '2026-12',
      );

      expect(_dates(items), {
        'extrabom': DateTime(2026, 11, 1),
        'sem-pista': DateTime(2026, 11, 4),
      });
    });
  });

  group('faturas do Pluggy', () {
    OpenFinanceBill bill(
      String id, {
      DateTime? close,
      DateTime? due,
      double total = 0,
    }) => OpenFinanceBill(
      id: id,
      dueDate: due ?? DateTime(2026, 11, 10),
      closeDate: close,
      totalAmount: total,
    );

    test('sem data de fechamento, ela sai do vencimento: 7 dias antes, como '
        'no Nubank', () {
      // Vence 04/12, fecha 27/11; vence 04/11, fecha 28/10.
      expect(OpenFinanceCardCycle.closingDayFromDue(DateTime(2026, 12, 4)), 27);
      expect(OpenFinanceCardCycle.closingDayFromDue(DateTime(2026, 11, 4)), 28);
      expect(
        OpenFinanceCardCycle.closingDayFromDueDates([
          bill('out', due: DateTime(2026, 11, 4)),
          bill('nov', due: DateTime(2026, 12, 4)),
        ]),
        27,
      );
      expect(OpenFinanceCardCycle.closingDayFromDueDates(const []), null);
    });

    test('fatura sem data de fechamento é a do ciclo pelo vencimento', () {
      final nov = bill('nov', due: DateTime(2026, 11, 27));
      final bills = [
        bill('out', due: DateTime(2026, 10, 27)),
        nov,
        bill('dez', due: DateTime(2026, 12, 27)),
      ];
      expect(
        OpenFinanceCardCycle.billOf(
          bills,
          from: DateTime(2026, 10, 28),
          to: DateTime(2026, 11, 27),
        ),
        nov,
      );
      // Fechamento 3, vencimento 10: a do ciclo vence uma semana depois.
      expect(
        OpenFinanceCardCycle.billOf(
          [bill('nov-10', due: DateTime(2026, 11, 10))],
          from: _from,
          to: _to,
        )?.id,
        'nov-10',
      );
    });

    test('o dia de fechamento sai da fatura fechada mais recente', () {
      expect(
        OpenFinanceCardCycle.closingDayFromBills([
          bill('set', close: DateTime(2026, 9, 2)),
          bill('nov', close: DateTime(2026, 11, 3)),
          bill('out', close: DateTime(2026, 10, 2)),
          bill('aberta'),
        ]),
        3,
      );
      expect(OpenFinanceCardCycle.closingDayFromBills([bill('aberta')]), null);
    });

    test('a fatura do ciclo é a que fechou nele', () {
      final nov = bill('nov', close: DateTime(2026, 11, 3));
      expect(
        OpenFinanceCardCycle.billOf(
          [bill('out', close: DateTime(2026, 10, 3)), nov, bill('aberta')],
          from: _from,
          to: _to,
        ),
        nov,
      );
    });

    test('fatura sem data de fechamento que vence antes do fim do ciclo é a '
        'anterior: não vale para ele', () {
      // Open Finance: todas sem fechamento. A que venceu em 27/10 é a do
      // ciclo anterior; a de 27/11 ainda não saiu.
      expect(
        OpenFinanceCardCycle.billOf(
          [
            bill('out', due: DateTime(2026, 10, 27)),
            bill('set', due: DateTime(2026, 9, 27)),
          ],
          from: DateTime(2026, 10, 28),
          to: DateTime(2026, 11, 27),
        ),
        null,
      );
      // Nem a que fechou fora do ciclo.
      expect(
        OpenFinanceCardCycle.billOf(
          [bill('out', close: DateTime(2026, 10, 3))],
          from: _from,
          to: _to,
        ),
        null,
      );
    });
  });

  test('compra à vista: entra pela data; fora da fatura fica de fora', () {
    final selected = _select([
      _tx('outubro', DateTime(2026, 10, 12)),
      _tx('primeiro-dia', DateTime(2026, 10, 4)),
      _tx('fechamento', DateTime(2026, 11, 3)),
      _tx('antes', DateTime(2026, 10, 3)),
      _tx('fatura-aberta', DateTime(2026, 11, 12)),
    ]);

    expect(_ids(selected), ['outubro', 'primeiro-dia', 'fechamento']);
  });

  test('a fatura inteira cai no mês do fechamento: compras do mês anterior '
      'entram no dia 1, as do mês ficam com a data', () {
    final selected = _select([
      _tx('outubro', DateTime(2026, 10, 12)),
      _tx('novembro', DateTime(2026, 11, 2)),
      _tx('fechamento', DateTime(2026, 11, 3)),
    ]);

    expect(_dates(selected), {
      'outubro': DateTime(2026, 11, 1),
      'novembro': DateTime(2026, 11, 2),
      'fechamento': DateTime(2026, 11, 3),
    });
  });

  test('parcela datada no fechamento é desta fatura; depois dele, da '
      'próxima', () {
    final selected = _select([
      _tx('compra', DateTime(2026, 10, 12)),
      _tx('shopee-3', DateTime(2026, 11, 3), installment: 3, installments: 5),
      _tx('shopee-4', DateTime(2026, 12, 3), installment: 4, installments: 5),
    ]);

    expect(_ids(selected), ['compra', 'shopee-3']);
    expect(_dates(selected)['shopee-3'], DateTime(2026, 11, 3));
  });

  test('parcela com a data da compra antiga, lançada nesta fatura, entra '
      'no dia 1', () {
    final selected = _select([
      _tx('compra', DateTime(2026, 10, 12)),
      _tx(
        'parcela',
        DateTime(2026, 8, 15),
        installment: 4,
        installments: 10,
        posted: DateTime(2026, 10, 6),
      ),
    ]);

    expect(_ids(selected), ['compra', 'parcela']);
    expect(_dates(selected)['parcela'], DateTime(2026, 11, 1));
    expect(selected.last.description, 'Compra parcela');
  });

  test('fatura real do Nubank (fechamento 27, aberta em 14/11): tudo o que '
      'está nela entra em novembro, as parcelas de 28/10 no dia 1', () {
    final from = DateTime(2026, 10, 28);
    final to = DateTime(2026, 11, 27);
    final selected = OpenFinanceCardCycle.select(
      [
        _tx('lanchonete', DateTime(2026, 11, 14)),
        _tx('posto', DateTime(2026, 11, 4)),
        _tx('jim', DateTime(2026, 11, 4), installment: 1, installments: 2),
        _tx('mercadolivre', DateTime(2026, 10, 31)),
        _tx(
          'temple',
          DateTime(2026, 10, 28),
          installment: 10,
          installments: 12,
        ),
        _tx(
          'shopee-3',
          DateTime(2026, 10, 28),
          installment: 3,
          installments: 5,
        ),
        // Pluggy data a parcela da fatura seguinte depois do fechamento.
        _tx('shopee-4', DateTime(2026, 12, 3), installment: 4, installments: 5),
        _tx('fatura-passada', DateTime(2026, 10, 20)),
      ],
      from: from,
      to: to,
    );

    expect(_dates(selected), {
      'lanchonete': DateTime(2026, 11, 14),
      'posto': DateTime(2026, 11, 4),
      'jim': DateTime(2026, 11, 4),
      'mercadolivre': DateTime(2026, 11, 1),
      'temple': DateTime(2026, 11, 1),
      'shopee-3': DateTime(2026, 11, 1),
    });
  });

  test('parcela com a fatura prevista igual à das compras entra; prevista '
      'para outra, não', () {
    final selected = _select([
      _tx('compra', DateTime(2026, 10, 12), forecast: '2026-11'),
      _tx(
        'parcela',
        DateTime(2026, 8, 15),
        installment: 4,
        installments: 10,
        forecast: '2026-11',
      ),
      _tx(
        'outra-fatura',
        DateTime(2026, 8, 20),
        installment: 3,
        installments: 10,
        forecast: '2026-10',
      ),
    ]);

    expect(_ids(selected), ['compra', 'parcela']);
  });

  test('banco que manda todas as parcelas com a data da compra: só a desta '
      'fatura entra', () {
    final selected = _select([
      _tx('avista', DateTime(2026, 10, 10), forecast: '2026-11'),
      _tx(
        'p1',
        DateTime(2026, 10, 12),
        installment: 1,
        installments: 3,
        forecast: '2026-11',
      ),
      _tx(
        'p2',
        DateTime(2026, 10, 12),
        installment: 2,
        installments: 3,
        forecast: '2026-12',
      ),
      _tx(
        'p3',
        DateTime(2026, 10, 12),
        installment: 3,
        installments: 3,
        forecast: '2027-01',
      ),
    ]);

    expect(_ids(selected), ['avista', 'p1']);
  });

  test('fatura fechada: a parcela com o mesmo billId das compras entra', () {
    final selected = _select([
      _tx('compra', DateTime(2026, 10, 5), billId: 'bill-nov'),
      _tx(
        'parcela',
        DateTime(2026, 6, 30),
        installment: 6,
        installments: 12,
        billId: 'bill-nov',
      ),
      _tx(
        'velha',
        DateTime(2026, 6, 30),
        installment: 5,
        installments: 12,
        billId: 'bill-out',
      ),
    ]);

    expect(_ids(selected), ['compra', 'parcela']);
  });

  test('o período da fatura: tudo o que tem data nele, com a data da '
      'cobrança', () {
    final items = OpenFinanceCardCycle.inPeriod(
      [
        _tx('antes', DateTime(2026, 10, 3)),
        _tx('outubro', DateTime(2026, 10, 12)),
        _tx(
          'parcela',
          DateTime(2026, 10, 4),
          installment: 4,
          installments: 10,
          billId: 'outra',
        ),
        _tx('fechamento', DateTime(2026, 11, 3)),
        _tx('depois', DateTime(2026, 11, 4)),
      ],
      from: _from,
      to: _to,
    );

    expect(_dates(items), {
      'outubro': DateTime(2026, 11, 1),
      'parcela': DateTime(2026, 11, 1),
      'fechamento': DateTime(2026, 11, 3),
    });
  });

  test('o pagamento da fatura anterior não é âncora: o billId dele não '
      'tira desta as parcelas', () {
    final selected = _select([
      _tx('compra', DateTime(2026, 10, 12)),
      OpenFinanceTransaction(
        id: 'pagamento',
        accountId: 'acc',
        description: 'Pagamento recebido',
        amount: -7169.71,
        date: DateTime(2026, 10, 4),
        operationType: 'PAGAMENTO_FATURA',
        billId: 'fatura-out',
      ),
      _tx(
        'parcela',
        DateTime(2026, 10, 4),
        installment: 10,
        installments: 12,
        billId: 'fatura-nov',
      ),
    ]);

    expect(_ids(selected), ['compra', 'pagamento', 'parcela']);
  });

  test('parcela sem pista de fatura: vale a data, como numa compra', () {
    final selected = _select([
      _tx('compra', DateTime(2026, 10, 5)),
      _tx(
        'parcela-dentro',
        DateTime(2026, 10, 20),
        installment: 2,
        installments: 3,
      ),
      _tx(
        'parcela-fora',
        DateTime(2026, 9, 20),
        installment: 2,
        installments: 3,
      ),
    ]);

    expect(_ids(selected), ['compra', 'parcela-dentro']);
  });
}
