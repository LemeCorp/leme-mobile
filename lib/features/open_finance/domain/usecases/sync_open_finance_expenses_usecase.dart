import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../../../cards/domain/entities/card.dart';
import '../../../cards/domain/repositories/card_repository.dart';
import '../../../expenses/domain/entities/external_expense.dart';
import '../../../expenses/domain/repositories/expenses_repository.dart';
import '../entities/open_finance_account.dart';
import '../entities/open_finance_bank.dart';
import '../entities/open_finance_sync.dart';
import '../entities/open_finance_transaction.dart';
import '../repositories/open_finance_repository.dart';
import '../services/open_finance_card_cycle_loader.dart';
import '../services/open_finance_expense_rules.dart';
import '../services/open_finance_sync_window.dart';

/// Dia do "Fechamento" das configurações financeiras do usuário; `null`
/// quando ele ainda não configurou.
typedef ClosingDayLoader = Future<int?> Function();

/// Leva os gastos do ciclo de despesas (de um fechamento ao seguinte, ver
/// [OpenFinanceSyncWindow]) das contas com a sincronização ligada para a
/// lista de despesas do Leme.
///
/// Nas contas de cartão, liga o cartão do Pluggy a um cartão do Leme pelo
/// final do número; se ainda não existir, cadastra. A API não importa a
/// mesma transação duas vezes, então rodar de novo é seguro.
class SyncOpenFinanceExpensesUseCase {
  final OpenFinanceRepository _openFinance;
  final CardRepository _cards;
  final ExpensesRepository _expenses;
  final ClosingDayLoader _closingDay;
  final DateTime Function() _now;
  late final OpenFinanceCardCycleLoader _cardCycles =
      OpenFinanceCardCycleLoader(_openFinance);

  SyncOpenFinanceExpensesUseCase(
    this._openFinance,
    this._cards,
    this._expenses, {
    ClosingDayLoader? closingDay,
    DateTime Function()? now,
  }) : _closingDay = closingDay ?? _noClosingDay,
       _now = now ?? DateTime.now;

  static Future<int?> _noClosingDay() async => null;

  /// Sincroniza todas as contas ligadas, ou só [accountId].
  Future<Either<ApiFailure, OpenFinanceSyncReport>> execute({
    String? accountId,
  }) async {
    final allSettings = (await _openFinance.getSyncSettings()).getOrElse(
      (_) => const {},
    );
    final enabled = {
      for (final MapEntry(:key, :value) in allSettings.entries)
        if (value.enabled && (accountId == null || key == accountId))
          key: value,
    };
    if (enabled.isEmpty) return const Right(OpenFinanceSyncReport.empty);

    final banksResult = await _openFinance.getLinkedBanks();
    if (banksResult case Left(:final value)) return Left(value);
    final banks = banksResult.getOrElse((_) => const []);

    final categories = (await _openFinance.getCategories()).fold(
      (_) => const <String, OpenFinanceCategory>{},
      (list) => {for (final category in list) category.id: category},
    );

    final run = _Run(_now(), await _closingDay());
    final results = <OpenFinanceAccountSync>[];
    for (final bank in banks) {
      for (final account in bank.accounts) {
        final settings = enabled[account.id];
        if (settings == null || !OpenFinanceExpenseRules.canSync(account)) {
          continue;
        }
        results.add(
          await _syncAccount(run, bank, account, settings, categories),
        );
      }
    }
    return Right(OpenFinanceSyncReport(results));
  }

  Future<OpenFinanceAccountSync> _syncAccount(
    _Run run,
    OpenFinanceBank bank,
    OpenFinanceAccount account,
    OpenFinanceSyncSettings settings,
    Map<String, OpenFinanceCategory> categories,
  ) async {
    final transactionsResult = account.isCreditCard
        ? await _cardTransactions(run, account, settings)
        : await _accountTransactions(run, account, settings);
    final (:from, :to, :transactions, :earlyPayments, :error) =
        transactionsResult;
    OpenFinanceAccountSync failed(String error) => OpenFinanceAccountSync(
      accountId: account.id,
      error: error,
      from: from,
      to: to,
    );
    if (error != null) return failed(error);

    var expenses = OpenFinanceExpenseRules.expensesFrom(
      account: account,
      transactions: transactions,
      categories: categories,
      earlyPayments: earlyPayments,
    );

    var updated = settings;
    if (account.isCreditCard) {
      // Cada compra vai para o cartão em que foi feita: o da conta ou um
      // virtual, pelo final do número que o Pluggy manda na transação.
      final digitsOf = {
        for (final transaction in transactions)
          transaction.id: OpenFinanceExpenseRules.cardDigitsFor(
            account,
            transaction,
          ),
      };
      final byCard = <String, List<ExternalExpense>>{account.lastDigits: []};
      for (final expense in expenses) {
        final digits = digitsOf[expense.externalId] ?? account.lastDigits;
        byCard.putIfAbsent(digits, () => []).add(expense);
      }

      final linked = <CreditCard>[];
      final withCards = <ExternalExpense>[];
      for (final MapEntry(key: digits, value: cardExpenses) in byCard.entries) {
        final card = await _lemeCard(run, bank, account, digits);
        if (card case Left(:final value)) return failed(value);
        final lemeCard = card.getOrElse((_) => throw StateError('sem cartão'));
        linked.add(lemeCard);
        withCards.addAll([
          for (final expense in cardExpenses) expense.withCard(lemeCard.id),
        ]);
      }
      expenses = withCards;
      final main = linked.first;
      updated = updated.copyWith(
        cardId: main.id,
        cardName: main.nome,
        linkedCards: [
          for (final card in linked)
            '${card.nome} •••• ${OpenFinanceExpenseRules.lemeFinal(card.finalNumero)}',
        ],
      );
    }

    final imported = await _expenses.importExpenses(expenses);
    if (imported case Left(:final value)) return failed(value.message);
    // Novas e corrigidas: as duas mudam a lista do mês.
    final created = imported
        .map((result) => result.changed)
        .getOrElse((_) => 0);

    await _openFinance.saveSyncSettings(
      account.id,
      updated.copyWith(
        lastSyncAt: run.startedAt,
        lastImported: created,
        periodFrom: from,
        periodTo: to,
      ),
    );
    return OpenFinanceAccountSync(
      accountId: account.id,
      imported: created,
      synced: expenses.length,
      found: transactions.length,
      from: from,
      to: to,
    );
  }

  /// Saídas da conta no ciclo do usuário (de um "Fechamento" ao seguinte),
  /// voltando até a última sincronização para não perder a virada.
  Future<_Transactions> _accountTransactions(
    _Run run,
    OpenFinanceAccount account,
    OpenFinanceSyncSettings settings,
  ) async {
    final (:from, :to) = OpenFinanceSyncWindow.of(
      today: run.startedAt,
      closingDay: run.closingDay,
      lastSyncAt: settings.lastSyncAt,
    );
    final result = await _openFinance.getTransactions(
      account.id,
      from: from,
      to: to,
    );
    return result.fold(
      (failure) => (
        from: from,
        to: to,
        transactions: const <OpenFinanceTransaction>[],
        earlyPayments: const <String, double>{},
        error: failure.message,
      ),
      (list) => (
        from: from,
        to: to,
        transactions: list,
        earlyPayments: const <String, double>{},
        error: null,
      ),
    );
  }

  /// Quantas faturas atrasadas uma sincronização recupera, no máximo.
  static const maxCatchUpBills = 3;

  /// Itens da fatura do mês do cartão (a que fecha neste mês), cujo ciclo é
  /// o do fechamento do próprio cartão, e das faturas que fecharam depois
  /// da última sincronização, para nenhuma se perder com o app fechado
  /// (ver [OpenFinanceCardCycleLoader]).
  Future<_Transactions> _cardTransactions(
    _Run run,
    OpenFinanceAccount account,
    OpenFinanceSyncSettings settings,
  ) async {
    final load = await _cardCycles.load(
      account,
      today: run.startedAt,
      closingDay: run.closingDay,
      lastSyncAt: settings.lastSyncAt,
      maxCatchUpBills: maxCatchUpBills,
    );
    return (
      from: load.from,
      to: load.to,
      transactions: load.transactions,
      earlyPayments: load.earlyPayments,
      error: load.failure?.message,
    );
  }

  /// O cartão do Leme com o final [digits]; sem ele, cadastra um novo.
  Future<Either<String, CreditCard>> _lemeCard(
    _Run run,
    OpenFinanceBank bank,
    OpenFinanceAccount account,
    String digits,
  ) async {
    if (run.cards == null) {
      final loaded = await _cards.getCards();
      if (loaded case Left(:final value)) return Left(value);
      run.cards = loaded.getOrElse((_) => const []).toList();
    }
    final sameNumber = run.cards!.where(
      (card) => OpenFinanceExpenseRules.sameCardNumber(
        card.finalNumero,
        OpenFinanceExpenseRules.lemeFinal(digits),
      ),
    );
    final match =
        sameNumber.where((card) => card.ativo).firstOrNull ??
        sameNumber.firstOrNull;
    if (match != null) return Right(match);

    final spec = OpenFinanceExpenseRules.cardFor(bank, account, digits: digits);
    final created = await _cards.createCard(
      nome: spec.nome,
      emissora: spec.emissora,
      bandeira: spec.bandeira,
      finalNumero: spec.finalNumero,
      nomeTitular: spec.nomeTitular,
      diaVencimento: spec.diaVencimento,
      diaFechamento: spec.diaFechamento,
      limiteDisponivel: spec.limite,
      cor: spec.cor,
      icone: spec.icone,
    );
    return created.map((card) {
      run.cards!.add(card);
      return card;
    });
  }
}

/// O que uma conta devolveu: o ciclo, as transações dele (no cartão, com o
/// quanto de cada pagamento abate a fatura) ou o erro.
typedef _Transactions = ({
  DateTime from,
  DateTime to,
  List<OpenFinanceTransaction> transactions,
  Map<String, double> earlyPayments,
  String? error,
});

/// Estado de uma rodada: quando começou, o dia do fechamento e os cartões
/// do Leme já carregados.
class _Run {
  final DateTime startedAt;
  final int? closingDay;
  List<CreditCard>? cards;

  _Run(this.startedAt, this.closingDay);
}
