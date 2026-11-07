import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/budget_overview.dart';
import '../repositories/budget_repository.dart';

class GetBudgetOverviewUseCase {
  final BudgetRepository _repository;

  GetBudgetOverviewUseCase(this._repository);

  Future<Either<ApiFailure, BudgetOverview>> execute() =>
      _repository.getOverview();
}
