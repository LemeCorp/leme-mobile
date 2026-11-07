import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/budget_allocation.dart';
import '../entities/budget_overview.dart';
import '../entities/budget_plan.dart';
import '../repositories/budget_repository.dart';

class SaveBudgetUseCase {
  final BudgetRepository _repository;

  SaveBudgetUseCase(this._repository);

  Future<Either<ApiFailure, BudgetOverview>> execute({
    required List<BudgetAllocation> items,
    required BudgetSource source,
  }) => _repository.saveBudget(items: items, source: source);
}
