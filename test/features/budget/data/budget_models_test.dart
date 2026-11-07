import 'package:finance_app_mobile/features/budget/data/models/budget_suggestion_model.dart';
import 'package:finance_app_mobile/features/budget/domain/entities/budget_plan.dart';
import 'package:flutter_test/flutter_test.dart';

import '../budget_fixtures.dart';

void main() {
  group('BudgetOverviewModel', () {
    test('lê o resumo sem planejamento salvo', () {
      final overview = overviewOf(overviewJson());

      expect(overview.cycle.label, '26/10 → 25/11');
      expect(overview.cycle.month, 11);
      expect(overview.cycle.daysRemaining, 19);
      expect(overview.income, 5000);
      expect(overview.commitments.total, 1300);
      expect(overview.distributable, 3200);
      expect(overview.committedIn('HOUSING'), 1000);
      expect(overview.committedIn('LEISURE'), 0);
      expect(overview.canDistribute, isTrue);
      expect(overview.budget, isNull);
    });

    test('lê o planejamento com o realizado por categoria', () {
      final plan = savedOverview.budget!;

      expect(plan.source, BudgetSource.ai);
      expect(plan.totalPlanned, 2700);
      expect(plan.totalSpent, 2500);
      expect(plan.items, hasLength(5));

      final food = plan.items[1];
      expect(food.category, 'FOOD');
      expect(food.remaining, -100);
      expect(food.status, BudgetCategoryStatus.red);
      expect(food.isOverPlanned, isTrue);
    });

    test('nada a distribuir não permite salvar nem sugerir', () {
      final overview = overviewOf(overviewJson(distributable: 0));

      expect(overview.canDistribute, isFalse);
    });

    test('status e origem desconhecidos não derrubam a tela', () {
      final overview = overviewOf(
        overviewJson(
          budget: planJson(
            source: 'NOVA',
            items: [categoryJson('FOOD', planned: 10, status: 'BLUE')],
          ),
        ),
      );

      expect(overview.budget!.source, BudgetSource.manual);
      expect(overview.budget!.items.single.status, BudgetCategoryStatus.green);
    });
  });

  group('BudgetCategory', () {
    test('progresso de categoria fora do planejamento', () {
      final unplanned = savedOverview.budget!.items.last;

      expect(unplanned.isUnplanned, isTrue);
      expect(unplanned.isCommitmentsOnly, isFalse);
      expect(unplanned.progress, 1);
    });

    test('categoria só com compromissos', () {
      final housing = savedOverview.budget!.items.first;

      expect(housing.isCommitmentsOnly, isTrue);
      expect(housing.progress, 1);
    });
  });

  group('BudgetSuggestionModel', () {
    Map<String, dynamic> json(String origin) => {
      'origin': origin,
      'summary': 'Resumo',
      'distributable': 3200.5,
      'suggestionsLeft': 9,
      'items': [
        {'category': 'FOOD', 'amount': 3200.5, 'reason': 'Motivo'},
        {'category': 'HEALTH', 'amount': 0, 'reason': null},
      ],
    };

    test('sugestão da IA', () {
      final suggestion = BudgetSuggestionModel.fromJson(json('AI')).toEntity();

      expect(suggestion.isFromAi, isTrue);
      expect(suggestion.suggestionsLeft, 9);
      expect(suggestion.reasonFor('FOOD'), 'Motivo');
      expect(suggestion.reasonFor('HEALTH'), isNull);
      expect(suggestion.reasonFor('TAXES'), isNull);
    });

    test('divisão padrão quando a IA falha', () {
      final model = BudgetSuggestionModel.fromJson(json('DEFAULT'));

      expect(model.toEntity().isFromAi, isFalse);
    });
  });
}
