import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/open_finance_account.dart';
import '../entities/open_finance_statement.dart';
import '../repositories/open_finance_repository.dart';
import '../services/open_finance_expense_rules.dart';
import '../services/open_finance_sync_window.dart';
import 'sync_open_finance_expenses_usecase.dart';

/// A fatura do cartão destrinchada, item a item, no mesmo período e com as
/// mesmas regras da sincronização: dá para conferir de onde vem o total.
class GetOpenFinanceStatementUseCase {
  final OpenFinanceRepository _repository;
  final ClosingDayLoader _closingDay;
  final DateTime Function() _now;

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
    final (:from, :to) = OpenFinanceSyncWindow.of(
      today: _now(),
      closingDay: await _closingDay(),
    );
    final result = await _repository.getTransactions(
      account.id,
      from: from,
      to: to,
    );
    return result.map((transactions) {
      final purchaseSign = OpenFinanceExpenseRules.cardPurchaseSign(
        transactions,
      );
      final items = [
        for (final transaction in transactions)
          if (transaction.amount != 0)
            OpenFinanceStatementItem(
              transaction: transaction,
              kind: OpenFinanceExpenseRules.cardItemKind(
                transaction,
                purchaseSign,
              ),
              description: OpenFinanceExpenseRules.itemDescription(transaction),
              value: transaction.accountAmount.abs(),
              cardDigits: OpenFinanceExpenseRules.cardDigitsFor(
                account,
                transaction,
              ),
              isVirtualCard:
                  transaction.cardDigits.isNotEmpty &&
                  transaction.cardDigits != account.lastDigits,
            ),
      ]..sort((a, b) => b.transaction.date.compareTo(a.transaction.date));
      return OpenFinanceStatement(from: from, to: to, items: items);
    });
  }
}
