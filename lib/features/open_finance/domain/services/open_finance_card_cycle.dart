import '../entities/open_finance_bill.dart';
import '../entities/open_finance_transaction.dart';
import 'open_finance_expense_rules.dart';

/// Uma fatura do cartão: os dias em que os itens são lançados nela ([from]
/// a [to], inclusive) e, quando se sabe, o mês do vencimento ("2026-12"),
/// que o Pluggy põe em cada item (`billForecastDate`).
typedef OpenFinanceBillPeriod = ({
  DateTime from,
  DateTime to,
  String? dueMonth,
});

/// Quais itens do cartão caem na fatura de [from] a [to] (o dia do
/// fechamento, ver `OpenFinanceSyncWindow.card`) e com que data entram no
/// Leme.
///
/// O Pluggy filtra por `date`, e nas parcelas essa data varia por banco: o
/// Nubank data cada parcela no primeiro dia da fatura em que ela é cobrada;
/// outros usam a data da compra, meses antes. Por isso o cartão é
/// buscado com [lookbackMonths] de folga e a seleção é feita aqui, pelos
/// campos que dizem em qual fatura o item cai:
///
/// 1. `date` na fatura e não é parcela (ou é a primeira): a compra foi feita
///    nela. São as âncoras: as faturas (`billId`) e os períodos de fatura
///    (`billForecastDate`) delas são os desta fatura.
/// 2. `billPostDate` na fatura: o banco lançou o item nela.
/// 3. `billForecastDate` ou `billId` igual ao de uma âncora.
/// 4. Sem nenhuma dessas pistas, vale a `date`, como numa compra à vista.
///
/// Uma parcela cuja fatura prevista é outra fica de fora mesmo com a `date`
/// nesta (banco que manda todas as parcelas com a data da compra).
///
/// O ciclo do cartão é o da fatura dele (ver `balanceCloseDate`), não o do
/// usuário: é nele que o banco encaixa as parcelas.
abstract final class OpenFinanceCardCycle {
  /// Quanto a busca longa recua: dá conta de parcelamentos em até 24 vezes.
  static const lookbackMonths = 24;

  /// Início da busca longa no Pluggy para uma fatura que começa em [from].
  static DateTime fetchFrom(DateTime from, {int months = lookbackMonths}) =>
      DateTime(from.year, from.month - months, from.day);

  /// Início da busca curta: o dia do fechamento anterior. Com fechamento 27,
  /// a busca vai de 27/10 a 27/11 — só a fatura. Ela basta quando o total
  /// dos itens bate com o total que o banco informa; senão, a busca refaz
  /// com [lookbackMonths].
  static DateTime shortFetchFrom(DateTime from) =>
      DateTime(from.year, from.month, from.day - 1);

  /// Dia de fechamento do cartão pelo histórico de faturas: o da fatura
  /// fechada mais recente. Nulo sem fatura com data de fechamento.
  static int? closingDayFromBills(List<OpenFinanceBill> bills) =>
      _latest([for (final bill in bills) ?bill.closeDate])?.day;

  /// Dias do fechamento ao vencimento, quando o banco não diz a data de
  /// fechamento: o Nubank fecha a fatura 7 dias antes de vencer (vence
  /// 04/12, fecha 27/11, e a fatura vai de 28/10 a 27/11).
  static const daysFromCloseToDue = 7;

  /// Dia de fechamento pelo vencimento [due] ([daysFromCloseToDue] antes).
  static int closingDayFromDue(DateTime due) =>
      DateTime(due.year, due.month, due.day - daysFromCloseToDue).day;

  /// Dia de fechamento pelo vencimento da fatura mais recente. No Open
  /// Finance a fatura costuma vir só com o vencimento.
  static int? closingDayFromDueDates(List<OpenFinanceBill> bills) =>
      switch (_latest([for (final bill in bills) bill.dueDate])) {
        final due? => closingDayFromDue(due),
        null => null,
      };

  static DateTime? _latest(List<DateTime> dates) {
    DateTime? latest;
    for (final date in dates) {
      if (latest == null || date.isAfter(latest)) latest = date;
    }
    return latest;
  }

  /// Um ciclo cabe em uma fatura: o vencimento dela vem até tantos dias
  /// depois do fim do ciclo.
  static const _maxDaysToDue = 45;

  /// A fatura do Pluggy do ciclo de [from] a [to]: a que fechou nele; sem
  /// data de fechamento, a primeira que vence a partir de [to].
  static OpenFinanceBill? billOf(
    List<OpenFinanceBill> bills, {
    required DateTime from,
    required DateTime to,
  }) {
    OpenFinanceBill? match;
    for (final bill in bills) {
      final close = bill.closeDate;
      if (close == null || close.isBefore(from) || close.isAfter(to)) continue;
      if (match == null || close.isAfter(match.closeDate!)) match = bill;
    }
    if (match != null) return match;

    final lastDue = to.add(const Duration(days: _maxDaysToDue));
    for (final bill in bills) {
      if (bill.closeDate != null) continue;
      final due = bill.dueDate;
      if (due.isBefore(to) || due.isAfter(lastDue)) continue;
      if (match == null || due.isBefore(match.dueDate)) match = bill;
    }
    return match;
  }

  /// As faturas pelo histórico do Pluggy (`GET /bills` com
  /// `billClosingDate`), da mais antiga às seguintes à de [today], e qual é
  /// a do mês (a que fecha no mês de [today]). Nulo sem fatura com data de
  /// fechamento.
  ///
  /// Uma fatura vai do fechamento da anterior até a véspera do dela: no
  /// Nubank, o que é lançado no dia do fechamento já é da seguinte (fechou
  /// 28/10; as parcelas lançadas em 28/10 são da que vence 04/12). As que
  /// ainda não fecharam seguem o padrão do histórico: o dia de vencimento
  /// mais comum (4) e quantos dias antes dele a fatura fecha (7: fecha 28/10
  /// para vencer 04/11, 27/11 para vencer 04/12).
  static ({List<OpenFinanceBillPeriod> periods, int current})?
  periodsFromBills(List<OpenFinanceBill> bills, {required DateTime today}) {
    final closed = {
      // Uma por mês de vencimento.
      for (final bill in [
        for (final bill in bills)
          if (bill.closeDate != null) bill,
      ]..sort((a, b) => a.closeDate!.compareTo(b.closeDate!)))
        _month(bill.dueDate): bill,
    }.values.toList();
    if (closed.isEmpty) return null;

    final dueDay = _mostCommon([for (final bill in bills) bill.dueDate.day]);
    DateTime nominalDue(DateTime month) {
      final lastDay = DateTime(month.year, month.month + 1, 0).day;
      return DateTime(
        month.year,
        month.month,
        dueDay > lastDay ? lastDay : dueDay,
      );
    }

    final gap = _mostCommon([
      for (final bill in closed)
        _days(bill.closeDate!, nominalDue(_month(bill.dueDate))),
    ]);
    DateTime closeOf(DateTime dueMonth) {
      final due = nominalDue(dueMonth);
      return DateTime(due.year, due.month, due.day - gap);
    }

    // (fechamento, mês do vencimento): uma estimada antes da primeira, as do
    // histórico e as seguintes até depois do mês de [today].
    final firstMonth = _month(closed.first.dueDate);
    final before = DateTime(firstMonth.year, firstMonth.month - 1);
    final closes = [
      (closeOf(before), before),
      for (final bill in closed) (bill.closeDate!, _month(bill.dueDate)),
    ];
    final horizon = DateTime(today.year, today.month + 2);
    while (closes.last.$1.isBefore(horizon)) {
      final last = closes.last.$2;
      final next = DateTime(last.year, last.month + 1);
      closes.add((closeOf(next), next));
    }

    final periods = <OpenFinanceBillPeriod>[
      for (var i = 1; i < closes.length; i++)
        (
          from: closes[i - 1].$1,
          to: DateTime(
            closes[i].$1.year,
            closes[i].$1.month,
            closes[i].$1.day - 1,
          ),
          dueMonth: _period(closes[i].$2),
        ),
    ];
    final day = DateTime(today.year, today.month, today.day);
    var current = [
      for (var i = 1; i < closes.length; i++)
        closes[i].$1.year == day.year && closes[i].$1.month == day.month,
    ].indexOf(true);
    if (current < 0) current = periods.indexWhere((p) => !p.to.isBefore(day));
    return (periods: periods, current: current);
  }

  /// A fatura do Pluggy que vence no mês [dueMonth] ("2026-12").
  static OpenFinanceBill? billDueIn(
    List<OpenFinanceBill> bills,
    String dueMonth,
  ) => bills.where((bill) => _period(bill.dueDate) == dueMonth).lastOrNull;

  static DateTime _month(DateTime date) => DateTime(date.year, date.month);

  static String _period(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}';

  static int _days(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  /// O valor que mais aparece; no empate, o menor.
  static int _mostCommon(List<int> values) {
    final counts = <int, int>{};
    for (final value in values) {
      counts[value] = (counts[value] ?? 0) + 1;
    }
    return (counts.entries.toList()..sort(
          (a, b) => b.value != a.value
              ? b.value.compareTo(a.value)
              : a.key.compareTo(b.key),
        ))
        .first
        .key;
  }

  /// Os itens da fatura, como o banco a monta: os do mês de vencimento
  /// [dueMonth] que o Pluggy põe em cada item (`billForecastDate`); sem
  /// ele, os lançados de [from] a [to]. Com a data da cobrança. A soma,
  /// tirando o pagamento da fatura anterior, é a fatura atual do app do
  /// banco.
  static List<OpenFinanceTransaction> inPeriod(
    List<OpenFinanceTransaction> all, {
    required DateTime from,
    required DateTime to,
    String? dueMonth,
  }) => [
    for (final t in all)
      if (dueMonth != null && t.billForecastDate != null
          ? t.billForecastDate == dueMonth
          : !t.postedOn.isBefore(from) && !t.postedOn.isAfter(to))
        t.copyWith(date: chargeDate(t, from: from, to: to)),
  ];

  /// Os itens da fatura de [from] a [to] pelas pistas de fatura, para os
  /// bancos que datam as parcelas no dia da compra (ver a classe).
  static List<OpenFinanceTransaction> select(
    List<OpenFinanceTransaction> all, {
    required DateTime from,
    required DateTime to,
  }) {
    bool inCycle(DateTime? day) =>
        day != null && !day.isBefore(from) && !day.isAfter(to);
    // Pagamentos e estornos não são âncoras: o pagamento é da fatura
    // anterior, e as pistas dele tirariam desta as parcelas dela.
    bool isAnchor(OpenFinanceTransaction t) =>
        inCycle(t.date) &&
        !t.isLaterInstallment &&
        !OpenFinanceExpenseRules.isCardCredit(t);

    final anchors = all.where(isAnchor);
    final bills = {for (final t in anchors) ?t.billId};
    final periods = {for (final t in anchors) ?t.billForecastDate};

    bool belongs(OpenFinanceTransaction t) {
      if (isAnchor(t) || inCycle(t.billPostDate)) return true;
      if (t.billForecastDate case final period? when periods.isNotEmpty) {
        return periods.contains(period);
      }
      if (t.billId case final bill? when bills.isNotEmpty) {
        return bills.contains(bill);
      }
      return inCycle(t.date);
    }

    return [
      for (final t in all)
        if (belongs(t))
          t.copyWith(
            date: chargeDate(t, from: from, to: to),
          ),
    ];
  }

  /// Dia com que o item entra no Leme. A lista do Leme é por mês, e a
  /// fatura inteira tem que cair no mês em que fecha (o de [to]): o item
  /// fica com a própria data quando ela já está nesse mês; os outros, como
  /// as compras do fim do mês anterior e as parcelas que o Nubank data no
  /// primeiro dia da fatura, entram no dia 1 desse mês.
  static DateTime chargeDate(
    OpenFinanceTransaction transaction, {
    required DateTime from,
    required DateTime to,
  }) {
    final date = transaction.postedOn;
    final inClosingMonth = date.year == to.year && date.month == to.month;
    return inClosingMonth && !date.isAfter(to) && !date.isBefore(from)
        ? date
        : DateTime(to.year, to.month);
  }
}
