import '../entities/open_finance_statement.dart';
import '../entities/open_finance_transaction.dart';
import 'open_finance_expense_rules.dart';

/// O que copiar para investigar uma fatura que não bate: o ciclo, o que
/// foi buscado e as transações cruas do Pluggy que importam para a seleção
/// (as parcelas, dentro e fora do ciclo, e algumas compras à vista como
/// referência). Em JSON, pronto para colar numa conversa.
abstract final class OpenFinanceStatementDiagnostics {
  /// A fatura como o app a montou, no formato do CSV que o app do Nubank
  /// exporta (`date,title,amount`; "1.234,56"; crédito "- 4,10"), para
  /// comparar linha a linha com o do banco. Como no banco, traz também o
  /// pagamento da fatura anterior; a soma sem ele é a fatura atual.
  static String billCsv(OpenFinanceStatement statement) {
    String day(OpenFinanceTransaction transaction) {
      // A data do Pluggy, não a da cobrança no Leme (dia 1).
      final raw = transaction.raw['date'];
      return raw is String && raw.length >= 10
          ? raw.substring(0, 10)
          : transaction.date.toIso8601String().split('T').first;
    }

    String amount(OpenFinanceStatementItem item) {
      final value = item.kind == OpenFinanceCardItemKind.payment
          ? -item.value
          : item.billValue;
      final cents = (value.abs() * 100).round();
      final reais = (cents ~/ 100).toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+$)'),
        (_) => '.',
      );
      final text = '$reais,${(cents % 100).toString().padLeft(2, '0')}';
      return value < 0 ? '"- $text"' : '"$text"';
    }

    String title(String text) => text.contains(RegExp('[,"]'))
        ? '"${text.replaceAll('"', '""')}"'
        : text;

    final rows = [...statement.items]
      ..sort((a, b) => day(b.transaction).compareTo(day(a.transaction)));
    return [
      'date,title,amount',
      for (final item in rows)
        '${day(item.transaction)},${title(item.description)},${amount(item)}',
    ].join('\n');
  }

  /// Parcelas mais recentes que entram no diagnóstico.
  static const maxInstallments = 60;

  /// Compras à vista do ciclo, como referência dos campos de fatura.
  static const maxReferences = 8;

  static Map<String, Object?> build(OpenFinanceStatement statement) {
    final inCycle = {for (final item in statement.items) item.transaction.id};
    String day(DateTime date) => date.toIso8601String().split('T').first;
    List<Map<String, Object?>> raw(Iterable<OpenFinanceTransaction> list) => [
      for (final transaction in list)
        {
          'inCycle': inCycle.contains(transaction.id),
          ...transaction.raw.isEmpty
              ? {
                  'id': transaction.id,
                  'description': transaction.description,
                  'amount': transaction.amount,
                  'date': day(transaction.date),
                  'installmentNumber': transaction.installmentNumber,
                  'totalInstallments': transaction.totalInstallments,
                }
              : transaction.raw,
        },
    ];

    final fetched = statement.fetched.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final installments = fetched.where((t) => t.isInstallment);
    final references = fetched.where(
      (t) => !t.isInstallment && inCycle.contains(t.id),
    );

    return {
      'cycle': {'from': day(statement.from), 'to': day(statement.to)},
      'billTotal': statement.billTotal,
      'itemsTotal': statement.total,
      'expensesTotal': statement.expensesTotal,
      'earlyPayments': statement.earlyPayments,
      'previousBillPayments': statement.payments,
      'fetchedFrom': day(statement.fetchedFrom),
      'fetched': statement.fetched.length,
      'inCycle': statement.items.length,
      'installmentsFetched': installments.length,
      'installmentsLeftOut': statement.leftOutInstallments.length,
      'installments': raw(installments.take(maxInstallments)),
      'references': raw(references.take(maxReferences)),
    };
  }
}
