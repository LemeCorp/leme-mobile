import 'package:fpdart/fpdart.dart';

import '../repositories/fixed_expenses_repository.dart';

class DeleteFixedExpenseUseCase {
  final FixedExpensesRepository _repository;

  DeleteFixedExpenseUseCase(this._repository);

  Future<Either<String, Unit>> execute(String id) {
    return _repository.deleteFixedExpense(id);
  }
}
