import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/open_finance_account.dart';
import '../entities/open_finance_bill.dart';
import '../entities/open_finance_transaction.dart';
import '../repositories/open_finance_repository.dart';
import 'open_finance_card_cycle.dart';
import 'open_finance_expense_rules.dart';
import 'open_finance_sync_window.dart';

/// A fatura do mês de um cartão, carregada do Pluggy.
class OpenFinanceCardCycleLoad {
  /// Ciclo atual: a fatura que fecha neste mês.
  final DateTime from;
  final DateTime to;

  /// Itens dos ciclos pedidos, sem repetição, com a data da cobrança.
  final List<OpenFinanceTransaction> transactions;

  /// Quanto de cada pagamento abate a fatura em que ele caiu, por id (ver
  /// [OpenFinanceExpenseRules.earlyPayments]).
  final Map<String, double> earlyPayments;

  /// Tudo o que o Pluggy devolveu desde [fetchedFrom], no ciclo ou não.
  final List<OpenFinanceTransaction> fetched;
  final DateTime fetchedFrom;

  /// A fatura oficial do ciclo atual (`GET /bills`), quando o banco manda.
  final OpenFinanceBill? bill;

  /// Erro ao buscar as transações; com ele, [transactions] fica vazio.
  final ApiFailure? failure;

  const OpenFinanceCardCycleLoad({
    required this.from,
    required this.to,
    required this.fetchedFrom,
    this.transactions = const [],
    this.earlyPayments = const {},
    this.fetched = const [],
    this.bill,
    this.failure,
  });
}

/// Busca no Pluggy os itens da fatura do mês de um cartão (e das faturas
/// que fecharam depois da última sincronização), gastando o mínimo de
/// requisição que dá para conferir.
///
/// **O período.** Pelo histórico de faturas do Pluggy (`GET /bills`), com
/// as datas de fechamento de verdade, que mudam de mês a mês (no Nubank,
/// 7 dias antes do vencimento: 28/10, 27/11)
/// ([OpenFinanceCardCycle.periodsFromBills]). Sem histórico, pelo dia de
/// fechamento: o da conta (`balanceCloseDate`), o do vencimento menos 7
/// dias ([OpenFinanceCardCycle.closingDayFromDue]) ou o "Fechamento" do
/// usuário.
///
/// **A fatura**, como o banco a monta: busca do fechamento anterior ao
/// deste (27/10 a 27/11), soma de tudo o que é desta fatura (pelo mês da
/// fatura que o Pluggy põe em cada item, ou pelo dia do lançamento) e, dos
/// pagamentos, só o que passa da fatura anterior abate
/// ([OpenFinanceExpenseRules.earlyPayments]). O total da anterior vem do
/// Pluggy; sem ele, o maior pagamento do período é o que a quitou — ou, se
/// assim não bater, nenhum.
///
/// **A conferência.** Fatura já fechada tem total oficial no Pluggy, e a
/// soma tem que bater com ele. A aberta não tem: o saldo do cartão no
/// Pluggy é o limite usado, não a fatura. Nela, a busca curta basta quando
/// o banco mostra que data as parcelas na fatura em que as cobra (uma
/// parcela desta fatura dentro da busca). Senão, a busca refaz com
/// [OpenFinanceCardCycle.lookbackMonths], para achar as parcelas datadas no
/// dia da compra, meses antes.
class OpenFinanceCardCycleLoader {
  final OpenFinanceRepository _repository;

  const OpenFinanceCardCycleLoader(this._repository);

  /// Folga ao comparar o total dos itens com o total oficial. O banco pode
  /// diferir em centavos da soma dos próprios itens (no Nubank, a fatura de
  /// 04/12 soma 5.407,19 e o app mostra 5.407,21); uma parcela esquecida
  /// nunca é tão pequena.
  static const tolerance = 0.10;

  /// A fatura do mês e, com [lastSyncAt], as que fecharam depois dele, até
  /// [maxCatchUpBills] por vez.
  Future<OpenFinanceCardCycleLoad> load(
    OpenFinanceAccount account, {
    required DateTime today,
    int? closingDay,
    DateTime? lastSyncAt,
    int maxCatchUpBills = 1,
  }) async {
    final bills = (await _repository.getBills(
      account.id,
    )).getOrElse((_) => const []);
    final lastDay = lastSyncAt == null
        ? null
        : DateTime(lastSyncAt.year, lastSyncAt.month, lastSyncAt.day);

    // Os ciclos pedidos (o do mês primeiro) e o anterior a cada um.
    final cycles = <OpenFinanceBillPeriod>[];
    final previous = <OpenFinanceBillPeriod?>[];
    final DateTime fetchTo;
    final history = OpenFinanceCardCycle.periodsFromBills(bills, today: today);
    if (history != null) {
      final (:periods, :current) = history;
      for (var i = current; i >= 0; i--) {
        if (cycles.isNotEmpty &&
            (cycles.length >= maxCatchUpBills ||
                lastDay == null ||
                periods[i].to.isBefore(lastDay))) {
          break;
        }
        cycles.add(periods[i]);
        previous.add(i > 0 ? periods[i - 1] : null);
      }
      // Até o dia do fechamento: o que entra nele já é da seguinte, mas a
      // busca é pela data da compra, que pode ser a véspera.
      final to = periods[current].to;
      fetchTo = DateTime(to.year, to.month, to.day + 1);
    } else {
      final dueDate = account.creditData?.balanceDueDate;
      final close =
          account.creditData?.balanceCloseDate?.day ??
          (dueDate == null
              ? null
              : OpenFinanceCardCycle.closingDayFromDue(dueDate)) ??
          OpenFinanceCardCycle.closingDayFromDueDates(bills) ??
          closingDay;
      OpenFinanceBillPeriod before(OpenFinanceBillPeriod cycle) {
        final p = OpenFinanceSyncWindow.previousCard(
          cycle.from,
          closingDay: close,
        );
        return (from: p.from, to: p.to, dueMonth: null);
      }

      final current = OpenFinanceSyncWindow.card(
        today: today,
        closingDay: close,
      );
      cycles.add((from: current.from, to: current.to, dueMonth: null));
      while (lastDay != null && cycles.length < maxCatchUpBills) {
        final candidate = before(cycles.last);
        if (candidate.to.isBefore(lastDay)) break;
        cycles.add(candidate);
      }
      previous.addAll([for (final cycle in cycles) before(cycle)]);
      fetchTo = current.to;
    }

    OpenFinanceBill? billOf(OpenFinanceBillPeriod? cycle) => cycle == null
        ? null
        : cycle.dueMonth != null
        ? OpenFinanceCardCycle.billDueIn(bills, cycle.dueMonth!)
        : OpenFinanceCardCycle.billOf(bills, from: cycle.from, to: cycle.to);
    final cycleBills = [for (final cycle in cycles) billOf(cycle)];
    // Os pagamentos de cada ciclo quitam primeiro a fatura anterior a ele.
    final previousTotals = [for (final p in previous) billOf(p)?.totalAmount];
    // Encargos (IOF, juros) estão no total da fatura, mas às vezes não vêm
    // como transações: com ou sem eles, confere.
    final targets = [
      for (final bill in cycleBills)
        if (bill == null)
          <double>[]
        else
          [
            bill.totalAmount.abs(),
            (bill.totalAmount - bill.financeCharges).abs(),
          ],
    ];

    List<_Reading> readingsOf(int i, List<OpenFinanceTransaction> items) {
      final previousTotal = previousTotals[i];
      final settled = previousTotal != null
          ? [previousTotal]
          : {OpenFinanceExpenseRules.largestPayment(items) ?? 0.0, 0.0};
      return [
        for (final bill in settled)
          _Reading(
            items,
            OpenFinanceExpenseRules.earlyPayments(items, previousBill: bill),
          ),
      ];
    }

    List<_Reading> inPeriod(int i, List<OpenFinanceTransaction> fetched) =>
        readingsOf(
          i,
          OpenFinanceCardCycle.inPeriod(
            fetched,
            from: cycles[i].from,
            to: cycles[i].to,
            dueMonth: cycles[i].dueMonth,
          ),
        );
    double distance(int i, _Reading reading) => targets[i]
        .map((target) => (reading.total - target).abs())
        .reduce((a, b) => a < b ? a : b);
    _Reading? matching(int i, List<_Reading> readings) => targets[i].isEmpty
        ? null
        : readings.where((r) => distance(i, r) <= tolerance).firstOrNull;
    // O banco data as parcelas na fatura em que as cobra: uma parcela desta
    // fatura (pelo mês dela no Pluggy) veio na busca curta.
    bool installmentsInBill(int i, List<_Reading> readings) =>
        cycles[i].dueMonth != null &&
        readings.first.items.any(
          (t) =>
              t.isLaterInstallment && t.billForecastDate == cycles[i].dueMonth,
        );

    var fetchedFrom = OpenFinanceCardCycle.shortFetchFrom(cycles.last.from);
    OpenFinanceCardCycleLoad failed(ApiFailure failure) =>
        OpenFinanceCardCycleLoad(
          from: cycles.first.from,
          to: cycles.first.to,
          fetchedFrom: fetchedFrom,
          bill: cycleBills.first,
          failure: failure,
        );

    final shortResult = await _repository.getTransactions(
      account.id,
      from: fetchedFrom,
      to: fetchTo,
    );
    if (shortResult case Left(:final value)) return failed(value);
    final short = shortResult.getOrElse((_) => const []);
    var fetched = short;
    final chosen = <_Reading?>[
      for (var i = 0; i < cycles.length; i++)
        if (inPeriod(i, short) case final readings)
          matching(i, readings) ??
              (targets[i].isEmpty && installmentsInBill(i, readings)
                  ? readings.first
                  : null),
    ];

    if (chosen.contains(null)) {
      fetchedFrom = OpenFinanceCardCycle.fetchFrom(cycles.last.from);
      final wideResult = await _repository.getTransactions(
        account.id,
        from: fetchedFrom,
        to: fetchTo,
      );
      if (wideResult case Left(:final value)) return failed(value);
      fetched = wideResult.getOrElse((_) => const []);
      for (var i = 0; i < cycles.length; i++) {
        if (chosen[i] != null) continue;
        final byPeriod = inPeriod(i, fetched);
        final selected = readingsOf(
          i,
          OpenFinanceCardCycle.select(
            fetched,
            from: cycles[i].from,
            to: cycles[i].to,
          ),
        );
        // Sem total oficial: com o mês da fatura nos itens, ele diz quais
        // são dela; sem ele, as pistas da seleção. Com total: a leitura que
        // bate, ou a mais perto dele (no empate, a do período).
        final forecast =
            cycles[i].dueMonth != null &&
            fetched.any((t) => t.billForecastDate != null);
        chosen[i] = targets[i].isEmpty
            ? (forecast ? byPeriod : selected).first
            : matching(i, [...byPeriod, ...selected]) ??
                  [...byPeriod, ...selected].reduce(
                    (best, r) => distance(i, r) < distance(i, best) ? r : best,
                  );
      }
    }

    final seen = <String>{};
    return OpenFinanceCardCycleLoad(
      from: cycles.first.from,
      to: cycles.first.to,
      transactions: [
        for (final reading in chosen)
          for (final transaction in reading!.items)
            if (seen.add(transaction.id)) transaction,
      ],
      earlyPayments: {for (final reading in chosen) ...reading!.early},
      fetched: fetched,
      fetchedFrom: fetchedFrom,
      bill: cycleBills.first,
    );
  }
}

/// Uma leitura da fatura de um ciclo: os itens, quanto de cada pagamento
/// abate dela e o total que dá.
class _Reading {
  final List<OpenFinanceTransaction> items;
  final Map<String, double> early;
  final double total;

  _Reading(this.items, this.early)
    : total = OpenFinanceExpenseRules.cardItemsTotal(
        items,
        earlyPayments: early,
      );
}
