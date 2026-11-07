import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/budget_allocation.dart';
import '../entities/budget_overview.dart';
import '../entities/budget_plan.dart';
import '../entities/budget_suggestion.dart';

/// Planejamento financeiro do ciclo atual. Os erros trazem o `code` da API
/// para a tela decidir o próximo passo (ex.: INCOME_REQUIRED leva a Renda e
/// metas).
abstract class BudgetRepository {
  Future<Either<ApiFailure, BudgetOverview>> getOverview();

  Future<Either<ApiFailure, BudgetOverview>> saveBudget({
    required List<BudgetAllocation> items,
    required BudgetSource source,
  });

  Future<Either<ApiFailure, BudgetSuggestion>> suggestBudget({
    required List<String> categories,
    String? priority,
  });
}
