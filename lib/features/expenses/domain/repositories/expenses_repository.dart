import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/expense.dart';
import '../entities/external_expense.dart';

abstract class ExpensesRepository {
  Future<Either<String, Expense>> createExpense({
    required String description,
    required double value,
    required String category,
    required String paymentMethod,
    required DateTime date,
    String? cardId,
    int? installments,
  });

  /// Importa despesas do Open Finance; as já importadas antes são ignoradas
  /// pela API.
  Future<Either<ApiFailure, ExpenseImportResult>> importExpenses(
    List<ExternalExpense> expenses,
  );
}
