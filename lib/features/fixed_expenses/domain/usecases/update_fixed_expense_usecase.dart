import 'package:fpdart/fpdart.dart';

import '../entities/fixed_expense.dart';
import '../repositories/fixed_expenses_repository.dart';

class UpdateFixedExpenseUseCase {
  final FixedExpensesRepository _repository;

  UpdateFixedExpenseUseCase(this._repository);

  Future<Either<String, FixedExpense>> execute({
    required String id,
    required String description,
    required double value,
    required String category,
    required String paymentMethod,
    required int dueDay,
    String? cardId,
  }) {
    return _repository.updateFixedExpense(
      id: id,
      description: description,
      value: value,
      category: category,
      paymentMethod: paymentMethod,
      dueDay: dueDay,
      cardId: cardId,
    );
  }
}
