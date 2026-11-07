import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/budget_suggestion.dart';
import '../repositories/budget_repository.dart';

class SuggestBudgetUseCase {
  final BudgetRepository _repository;

  SuggestBudgetUseCase(this._repository);

  Future<Either<ApiFailure, BudgetSuggestion>> execute({
    required List<String> categories,
    String? priority,
  }) => _repository.suggestBudget(categories: categories, priority: priority);
}
