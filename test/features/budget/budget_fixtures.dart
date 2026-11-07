import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/budget/data/models/budget_overview_model.dart';
import 'package:finance_app_mobile/features/budget/domain/entities/budget_allocation.dart';
import 'package:finance_app_mobile/features/budget/domain/entities/budget_overview.dart';
import 'package:finance_app_mobile/features/budget/domain/entities/budget_plan.dart';
import 'package:finance_app_mobile/features/budget/domain/entities/budget_suggestion.dart';
import 'package:finance_app_mobile/features/budget/domain/repositories/budget_repository.dart';
import 'package:fpdart/fpdart.dart';

/// Linha do planejamento no formato de `toCategory` do backend.
Map<String, dynamic> categoryJson(
  String category, {
  required num planned,
  num reserved = 0,
  num? allocated,
  num spent = 0,
  num dailyRemaining = 0,
  String status = 'GREEN',
}) => {
  'category': category,
  'planned': planned,
  'reserved': reserved,
  'allocated': allocated ?? planned - reserved,
  'spent': spent,
  'remaining': planned - spent,
  'dailyRemaining': dailyRemaining,
  'status': status,
};

Map<String, dynamic> planJson({
  String source = 'MANUAL',
  required List<Map<String, dynamic>> items,
}) {
  final planned = items.fold<num>(0, (sum, i) => sum + (i['planned'] as num));
  final spent = items.fold<num>(0, (sum, i) => sum + (i['spent'] as num));
  return {
    'id': 'budget-1',
    'source': source,
    'income': 5000,
    'savingsGoal': 500,
    'totalPlanned': planned,
    'totalSpent': spent,
    'totalRemaining': planned - spent,
    'items': items,
    'updatedAt': '2026-11-02T12:00:00.000Z',
  };
}

/// Resumo no formato de `toOverview` do backend. Salário de 5.000, meta de 500
/// e 1.300 em compromissos: sobram 3.200.
Map<String, dynamic> overviewJson({
  num distributable = 3200,
  num availableWithoutGoal = 3700,
  List<Map<String, dynamic>> committed = const [
    {'category': 'HOUSING', 'amount': 1000},
    {'category': 'FOOD', 'amount': 300},
  ],
  Map<String, dynamic>? budget,
}) => {
  'cycle': {
    'year': 2026,
    'month': 11,
    'startDate': '2026-10-26T03:00:00.000Z',
    'endDate': '2026-11-25T03:00:00.000Z',
    'label': '26/10 → 25/11',
    'daysRemaining': 19,
  },
  'income': 5000,
  'savingsGoal': 500,
  'commitments': {
    'fixedExpenses': 1000,
    'installments': 200,
    'loans': 0,
    'expenses': 100,
    'total': 1300,
  },
  'committedByCategory': committed,
  'distributable': distributable,
  'availableWithoutGoal': availableWithoutGoal,
  'budget': budget,
};

BudgetOverview overviewOf(Map<String, dynamic> json) =>
    BudgetOverviewModel.fromJson(json).toEntity();

/// Planejamento salvo no início do ciclo: Alimentação estourada, Lazer perto
/// do limite, Moradia só com compromissos e Vestuário fora do plano.
BudgetOverview get savedOverview => overviewOf(
  overviewJson(
    distributable: 900,
    // Na API, o comprometido de cada categoria é o próprio `spent` dela.
    committed: const [
      {'category': 'HOUSING', 'amount': 1000},
      {'category': 'FOOD', 'amount': 900},
      {'category': 'LEISURE', 'amount': 420},
      {'category': 'HEALTH', 'amount': 100},
      {'category': 'CLOTHING', 'amount': 80},
    ],
    budget: planJson(
      source: 'AI',
      items: [
        categoryJson('HOUSING', planned: 1000, reserved: 1000, spent: 1000),
        categoryJson(
          'FOOD',
          planned: 800,
          reserved: 300,
          spent: 900,
          status: 'RED',
        ),
        categoryJson(
          'LEISURE',
          planned: 500,
          spent: 420,
          dailyRemaining: 4.21,
          status: 'YELLOW',
        ),
        categoryJson('HEALTH', planned: 400, spent: 100, dailyRemaining: 15.79),
        categoryJson('CLOTHING', planned: 0, spent: 80, status: 'YELLOW'),
      ],
    ),
  ),
);

BudgetSuggestion suggestionOf({
  bool isFromAi = true,
  int suggestionsLeft = 9,
  double distributable = 3200,
}) => BudgetSuggestion(
  isFromAi: isFromAi,
  summary: 'Priorizei alimentação e saúde.',
  distributable: distributable,
  suggestionsLeft: suggestionsLeft,
  items: [
    BudgetSuggestionItem(
      category: 'FOOD',
      amount: distributable - 1000,
      reason: 'Maior gasto dos últimos ciclos',
    ),
    const BudgetSuggestionItem(category: 'HEALTH', amount: 1000),
    const BudgetSuggestionItem(category: 'LEISURE', amount: 0),
  ],
);

class FakeBudgetRepository implements BudgetRepository {
  Either<ApiFailure, BudgetOverview>? overviewResult;
  Either<ApiFailure, BudgetOverview>? saveResult;
  Either<ApiFailure, BudgetSuggestion>? suggestionResult;

  int overviewCalls = 0;
  List<BudgetAllocation>? savedItems;
  BudgetSource? savedSource;
  List<String>? suggestedCategories;
  String? suggestedPriority;

  @override
  Future<Either<ApiFailure, BudgetOverview>> getOverview() async {
    overviewCalls++;
    return overviewResult ?? Right(overviewOf(overviewJson()));
  }

  @override
  Future<Either<ApiFailure, BudgetOverview>> saveBudget({
    required List<BudgetAllocation> items,
    required BudgetSource source,
  }) async {
    savedItems = items;
    savedSource = source;
    return saveResult ?? Right(savedOverview);
  }

  @override
  Future<Either<ApiFailure, BudgetSuggestion>> suggestBudget({
    required List<String> categories,
    String? priority,
  }) async {
    suggestedCategories = categories;
    suggestedPriority = priority;
    return suggestionResult ?? Right(suggestionOf());
  }
}
