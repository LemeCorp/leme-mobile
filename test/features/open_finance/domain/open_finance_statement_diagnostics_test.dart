import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_statement.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_transaction.dart';
import 'package:finance_app_mobile/features/open_finance/domain/services/open_finance_expense_rules.dart';
import 'package:finance_app_mobile/features/open_finance/domain/services/open_finance_statement_diagnostics.dart';
import 'package:flutter_test/flutter_test.dart';

OpenFinanceTransaction _tx(
  String id,
  DateTime date, {
  int? installment,
  int? installments,
  Map<String, Object?> raw = const {},
}) => OpenFinanceTransaction(
  id: id,
  accountId: 'acc',
  description: 'Compra $id',
  amount: 100,
  date: date,
  installmentNumber: installment,
  totalInstallments: installments,
  raw: raw,
);

OpenFinanceStatementItem _item(OpenFinanceTransaction transaction) =>
    OpenFinanceStatementItem(
      transaction: transaction,
      kind: OpenFinanceCardItemKind.purchase,
      description: transaction.description,
      value: transaction.amount,
      cardDigits: '8841',
      isVirtualCard: false,
    );

void main() {
  final compra = _tx(
    'compra',
    DateTime(2026, 11, 12),
    raw: {'id': 'compra', 'creditCardMetadata': null},
  );
  final parcelaDentro = _tx(
    'dentro',
    DateTime(2026, 11, 6),
    installment: 4,
    installments: 10,
  );
  final parcelaFora = _tx(
    'fora',
    DateTime(2026, 8, 15),
    installment: 3,
    installments: 10,
    raw: {
      'id': 'fora',
      'date': '2026-08-15T00:00:00.000Z',
      'creditCardMetadata': {'installmentNumber': 3, 'totalInstallments': 10},
    },
  );
  final antiga = _tx('antiga', DateTime(2025, 1, 1));

  final statement = OpenFinanceStatement(
    from: DateTime(2026, 11, 3),
    to: DateTime(2026, 12, 3),
    items: [_item(compra), _item(parcelaDentro)],
    fetchedFrom: DateTime(2024, 11, 3),
    fetched: [antiga, parcelaFora, compra, parcelaDentro],
  );

  test('as parcelas que ficaram fora do ciclo', () {
    expect(statement.leftOutInstallments.map((t) => t.id), ['fora']);
  });

  test('o JSON traz o ciclo, os totais e as transações cruas que importam', () {
    final json = OpenFinanceStatementDiagnostics.build(statement);

    expect(json['cycle'], {'from': '2026-11-03', 'to': '2026-12-03'});
    expect(json['fetchedFrom'], '2024-11-03');
    expect(json['fetched'], 4);
    expect(json['inCycle'], 2);
    expect(json['installmentsFetched'], 2);
    expect(json['installmentsLeftOut'], 1);

    final installments = json['installments'] as List;
    expect(installments.map((e) => (e as Map)['id']), ['dentro', 'fora']);
    expect((installments.first as Map)['inCycle'], isTrue);
    final fora = installments.last as Map;
    expect(fora['inCycle'], isFalse);
    expect(fora['date'], '2026-08-15T00:00:00.000Z');
    expect(fora['creditCardMetadata'], isA<Map>());

    final references = json['references'] as List;
    expect(references.map((e) => (e as Map)['id']), ['compra']);
  });

  test('a fatura em CSV, no formato do Nubank, com a data do Pluggy', () {
    OpenFinanceStatementItem item(
      String id,
      String description,
      OpenFinanceCardItemKind kind,
      double value, {
      double? billValue,
    }) => OpenFinanceStatementItem(
      transaction: OpenFinanceTransaction(
        id: id,
        accountId: 'acc',
        description: description,
        amount: value,
        // No Leme a parcela entra no dia 1; no CSV vai a data do Pluggy.
        date: DateTime(2026, 11, 1),
        raw: {'date': '2026-10-28T00:00:00.000Z'},
      ),
      kind: kind,
      description: description,
      value: value,
      billValue: billValue,
      cardDigits: '8841',
      isVirtualCard: false,
    );

    final csv = OpenFinanceStatementDiagnostics.billCsv(
      OpenFinanceStatement(
        from: DateTime(2026, 10, 28),
        to: DateTime(2026, 11, 27),
        items: [
          item(
            'p',
            'Rca*1058358p1 - Parcela 9/10',
            OpenFinanceCardItemKind.purchase,
            1186.29,
          ),
          item(
            'v',
            'IOF de volta de Hetzner, Gmbh',
            OpenFinanceCardItemKind.fee,
            1.17,
            billValue: -1.17,
          ),
          item(
            'f',
            'Pagamento recebido',
            OpenFinanceCardItemKind.payment,
            7169.71,
          ),
          item(
            'a',
            'Pagamento recebido',
            OpenFinanceCardItemKind.earlyPayment,
            95,
          ),
        ],
      ),
    );

    expect(
      csv,
      'date,title,amount\n'
      '2026-10-28,Rca*1058358p1 - Parcela 9/10,"1.186,29"\n'
      '2026-10-28,"IOF de volta de Hetzner, Gmbh","- 1,17"\n'
      '2026-10-28,Pagamento recebido,"- 7.169,71"\n'
      '2026-10-28,Pagamento recebido,"- 95,00"',
    );
  });

  test('sem JSON cru (testes), sai um resumo da transação', () {
    final json = OpenFinanceStatementDiagnostics.build(statement);
    final dentro = (json['installments'] as List).first as Map;

    expect(dentro['installmentNumber'], 4);
    expect(dentro['totalInstallments'], 10);
    expect(dentro['date'], '2026-11-06');
  });
}
