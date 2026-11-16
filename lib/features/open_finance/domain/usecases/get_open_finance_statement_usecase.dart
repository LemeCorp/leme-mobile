import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/open_finance_account.dart';
import '../entities/open_finance_statement.dart';
import '../entities/open_finance_transaction.dart';
import '../repositories/open_finance_repository.dart';
import '../services/open_finance_card_cycle_loader.dart';
import '../services/open_finance_expense_rules.dart';
import 'sync_open_finance_expenses_usecase.dart';

/// A fatura do mês do cartão destrinchada, item a item, com as
/// mesmas regras da sincronização: dá para conferir de onde vem o total.
class GetOpenFinanceStatementUseCase {
  final OpenFinanceRepository _repository;
  final ClosingDayLoader _closingDay;
  final DateTime Function() _now;
  late final OpenFinanceCardCycleLoader _cardCycles =
      OpenFinanceCardCycleLoader(_repository);

  GetOpenFinanceStatementUseCase(
    this._repository, {
    ClosingDayLoader? closingDay,
    DateTime Function()? now,
  }) : _closingDay = closingDay ?? _noClosingDay,
       _now = now ?? DateTime.now;

  static Future<int?> _noClosingDay() async => null;

  Future<Either<ApiFailure, OpenFinanceStatement>> execute(
    OpenFinanceAccount account,
  ) async {
    // A fatura do mês do cartão, como na sincronização.
    final load = await _cardCycles.load(
      account,
      today: _now(),
      closingDay: await _closingDay(),
    );
    if (load.failure case final failure?) return Left(failure);

    // A categoria ajuda a separar tarifas e investimentos das compras.
    final categories = (await _repository.getCategories()).fold(
      (_) => const <String, OpenFinanceCategory>{},
      (list) => {for (final category in list) category.id: category},
    );
    final purchaseSign = OpenFinanceExpenseRules.cardPurchaseSign(
      load.transactions,
    );
    OpenFinanceStatementItem itemOf(OpenFinanceTransaction transaction) {
      var kind = OpenFinanceExpenseRules.cardItemKind(
        transaction,
        purchaseSign,
        categories[transaction.categoryId],
      );
      var value = transaction.accountAmount.abs();
      // A parte do pagamento que passa da fatura anterior abate desta.
      if (load.earlyPayments[transaction.id] case final early?
          when kind == OpenFinanceCardItemKind.payment) {
        kind = OpenFinanceCardItemKind.earlyPayment;
        value = early;
      }
      return OpenFinanceStatementItem(
        transaction: transaction,
        kind: kind,
        description: OpenFinanceExpenseRules.itemDescription(transaction),
        value: value,
        billValue: kind == OpenFinanceCardItemKind.payment
            ? 0
            : kind == OpenFinanceCardItemKind.earlyPayment
            ? -value
            : OpenFinanceExpenseRules.billAmount(
                transaction,
                kind,
                purchaseSign,
              ),
        cardDigits: OpenFinanceExpenseRules.cardDigitsFor(account, transaction),
        isVirtualCard:
            transaction.cardDigits.isNotEmpty &&
            transaction.cardDigits != account.lastDigits,
      );
    }

    final items = [
      for (final transaction in load.transactions)
        if (transaction.amount != 0) itemOf(transaction),
    ]..sort((a, b) => b.transaction.date.compareTo(a.transaction.date));
    return Right(
      OpenFinanceStatement(
        from: load.from,
        to: load.to,
        items: items,
        fetchedFrom: load.fetchedFrom,
        fetched: load.fetched,
        bill: load.bill,
      ),
    );
  }
}
