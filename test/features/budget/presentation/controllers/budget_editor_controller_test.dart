import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/budget/domain/entities/budget_allocation.dart';
import 'package:finance_app_mobile/features/budget/domain/entities/budget_plan.dart';
import 'package:finance_app_mobile/features/budget/domain/usecases/save_budget_usecase.dart';
import 'package:finance_app_mobile/features/budget/domain/usecases/suggest_budget_usecase.dart';
import 'package:finance_app_mobile/features/budget/presentation/controllers/budget_editor_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../budget_fixtures.dart';

void main() {
  late FakeBudgetRepository repository;
  late BudgetEditorController controller;

  setUp(() {
    repository = FakeBudgetRepository();
    controller = BudgetEditorController(
      SaveBudgetUseCase(repository),
      SuggestBudgetUseCase(repository),
    );
  });

  group('início', () {
    test('sem planejamento, começa zerado', () {
      controller.start(overviewOf(overviewJson()));

      expect(controller.distributable, 3200);
      expect(controller.distributed, 0);
      expect(controller.left, 3200);
      expect(controller.canSave, isFalse);
    });

    test('editar parte do que resta, não do valor distribuído', () {
      // 500 distribuídos, 300 gastos: o valor livre encolheu para 200. Usar
      // os 500 daria BUDGET_EXCEEDED sem o usuário ter mudado nada.
      controller.start(
        overviewOf(
          overviewJson(
            distributable: 200,
            budget: planJson(
              items: [
                categoryJson('FOOD', planned: 500, allocated: 500, spent: 300),
              ],
            ),
          ),
        ),
      );

      expect(controller.amountOf('FOOD'), 200);
      expect(controller.left, 0);
      expect(controller.canSave, isTrue);
    });

    test('categoria estourada ou só com compromissos começa zerada', () {
      controller.start(savedOverview);

      expect(controller.amountOf('FOOD'), 0);
      expect(controller.amountOf('HOUSING'), 0);
      expect(controller.amountOf('LEISURE'), 80);
      expect(controller.amountOf('HEALTH'), 300);
      expect(controller.amountOf('CLOTHING'), 0);
    });
  });

  group('valores', () {
    setUp(() => controller.start(overviewOf(overviewJson(distributable: 100))));

    test('soma em centavos, sem erro de ponto flutuante', () {
      // Em double, 0.1 + 0.2 passa de 0.3 e bloquearia o salvar.
      controller
        ..start(overviewOf(overviewJson(distributable: 0.3)))
        ..setAmount('FOOD', 0.1)
        ..setAmount('HEALTH', 0.2);

      expect(controller.distributed, 0.3);
      expect(controller.left, 0);
      expect(controller.isOverLimit, isFalse);
      expect(controller.canSave, isTrue);
    });

    test('passar do valor livre impede salvar', () {
      controller.setAmount('FOOD', 100.01);

      expect(controller.isOverLimit, isTrue);
      expect(controller.left, closeTo(-0.01, 1e-9));
      expect(controller.canSave, isFalse);
    });

    test('a prévia soma o comprometido, como o backend ao salvar', () {
      controller
        ..start(overviewOf(overviewJson()))
        ..setAmount('FOOD', 100)
        ..setAmount('HEALTH', 50);

      expect(controller.plannedByCategory, {
        'HOUSING': 1000,
        'FOOD': 400,
        'HEALTH': 50,
      });
    });

    test('editar mantém o planejado de cada categoria na prévia', () {
      controller.start(savedOverview);

      expect(controller.plannedByCategory['LEISURE'], 500);
      expect(controller.plannedByCategory['HEALTH'], 400);
    });

    test('zerar uma categoria tira ela da distribuição', () {
      controller
        ..setAmount('FOOD', 10)
        ..setAmount('FOOD', 0);

      expect(controller.filledCategories, isEmpty);
      expect(controller.canSave, isFalse);
    });
  });

  group('sugestão', () {
    setUp(() => controller.start(overviewOf(overviewJson())));

    test('pedir não muda os valores', () async {
      controller.setAmount('TAXES', 50);

      final suggestion = await controller.requestSuggestion(
        categories: const ['FOOD', 'HEALTH'],
        priority: 'Saúde',
      );

      expect(suggestion, isNotNull);
      expect(repository.suggestedCategories, ['FOOD', 'HEALTH']);
      expect(repository.suggestedPriority, 'Saúde');
      expect(controller.amountOf('TAXES'), 50);
      expect(controller.suggestionsLeft, 9);
    });

    test('aplicar substitui todos os valores', () {
      controller
        ..setAmount('TAXES', 50)
        ..applySuggestion(suggestionOf());

      expect(controller.amountOf('TAXES'), 0);
      expect(controller.amountOf('FOOD'), 2200);
      expect(controller.amountOf('HEALTH'), 1000);
      expect(controller.left, 0);
    });

    test('usa o valor livre da resposta, que é o mais recente', () {
      controller.applySuggestion(suggestionOf(distributable: 3000));

      expect(controller.distributable, 3000);
      expect(controller.left, 0);
    });

    test('limite do ciclo bloqueia novos pedidos', () async {
      repository.suggestionResult = const Left(
        ApiFailure('Você já usou as 10 sugestões', code: 'AI_LIMIT_REACHED'),
      );

      final suggestion = await controller.requestSuggestion(
        categories: const ['FOOD'],
      );

      expect(suggestion, isNull);
      expect(controller.errorMessage, 'Você já usou as 10 sugestões');
      expect(controller.canSuggest, isFalse);
    });

    test('outros erros deixam tentar de novo', () async {
      repository.suggestionResult = const Left(ApiFailure('Sem conexão'));

      await controller.requestSuggestion(categories: const ['FOOD']);

      expect(controller.errorMessage, 'Sem conexão');
      expect(controller.canSuggest, isTrue);
    });
  });

  group('salvar', () {
    setUp(() => controller.start(overviewOf(overviewJson())));

    test('envia só as categorias com valor, como manual', () async {
      controller
        ..setAmount('FOOD', 100)
        ..setAmount('HEALTH', 0);

      final saved = await controller.save();

      expect(saved, savedOverview);
      expect(repository.savedSource, BudgetSource.manual);
      expect(repository.savedItems, const [
        BudgetAllocation(category: 'FOOD', amount: 100),
      ]);
    });

    test('sugestão da IA, mesmo ajustada, salva como IA', () async {
      controller
        ..applySuggestion(suggestionOf())
        ..setAmount('FOOD', 2000);

      await controller.save();

      expect(repository.savedSource, BudgetSource.ai);
      expect(repository.savedItems, const [
        BudgetAllocation(category: 'FOOD', amount: 2000),
        BudgetAllocation(category: 'HEALTH', amount: 1000),
      ]);
    });

    test('editar um plano da IA mantém a origem', () async {
      controller
        ..start(savedOverview)
        ..setAmount('HEALTH', 200);

      await controller.save();

      expect(repository.savedSource, BudgetSource.ai);
    });

    test('divisão padrão, sem IA, salva como manual', () async {
      controller.applySuggestion(suggestionOf(isFromAi: false));

      await controller.save();

      expect(repository.savedSource, BudgetSource.manual);
    });

    test('erro devolve null e mantém o que foi preenchido', () async {
      repository.saveResult = const Left(
        ApiFailure('Passou do valor livre', code: 'BUDGET_EXCEEDED'),
      );
      controller.setAmount('FOOD', 100);

      final saved = await controller.save();

      expect(saved, isNull);
      expect(controller.errorMessage, 'Passou do valor livre');
      expect(controller.amountOf('FOOD'), 100);
      expect(controller.isSaving, isFalse);
    });
  });
}
